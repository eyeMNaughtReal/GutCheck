import SwiftUI
import VisionKit

struct BarcodeEntryView: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage(ExternalLookupProvider.openFoodFacts.preferenceKey) private var allowed = false
    @State private var code = ""
    @State private var scanning = false
    @State private var searching = false
    @State private var message: String?
    @State private var item: FoodItem?
    let manual: () -> Void

    static func valid(_ code: String) -> Bool {
        guard [8, 12, 13, 14].contains(code.utf8.count),
              code.utf8.allSatisfy({ (48...57).contains($0) }) else { return false }
        var sum = 0
        for (index, digit) in code.utf8.reversed().enumerated() {
            sum += Int(digit - 48) * (index.isMultiple(of: 2) ? 1 : 3)
        }
        return sum.isMultiple(of: 10)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Product number") {
#if DEBUG && targetEnvironment(simulator) && GUTCHECK_DEMO
                    Button("Review sample barcode") {
                        code = "4006381333931"
                        var product = DemoJournal.plate()[1]
                        product.source = .barcode
                        product.barcodeValue = code
                        item = product
                    }
#endif
                    TextField("Barcode digits", text: $code)
                        .keyboardType(.numberPad).autocorrectionDisabled()
                        .accessibilityLabel("Barcode digits")
                        .accessibilityHint("Include any leading zeros")
                        .accessibilityIdentifier("barcode.number")
                        .onChange(of: code) { message = nil }
                    if DataScannerViewController.isSupported {
                        Button("Scan barcode", systemImage: "barcode.viewfinder") {
                            Task {
                                if await PermissionManager.shared.requestCameraPermission(),
                                   DataScannerViewController.isAvailable {
                                    scanning = true
                                } else {
                                    message = "Camera unavailable. Enter the digits instead."
                                }
                            }
                        }
                    } else {
                        Text("On this device, enter the number printed under the barcode.")
                    }
                    if !code.isEmpty && !Self.valid(code) { Text("Check the digits and include any leading zeros.") }
                    if let message { Text(message) }
                }.disabled(searching)
                Section {
                    if allowed && ExternalLookupProvider.openFoodFacts.isAvailableInBuild {
                        Text("Looking up a product sends only the barcode and request metadata to Open Food Facts.")
                        Button("Look up product") { searching = true }
                            .disabled(searching || !Self.valid(code))
                        if searching { ProgressView("Looking up product") }
                    } else {
                        Text("Online lookup is off. You can still enter the food manually.")
                        NavigationLink("Online lookup permissions") { ExternalLookupSettingsView() }
                    }
                    Button("Add food manually") { manual(); dismiss() }.disabled(searching)
                }
            }
            .navigationTitle("Barcode")
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
            .sheet(isPresented: $scanning) {
                NavigationStack {
                    ProductScanner { result in
                        scanning = false
                        if let result { code = result }
                        else { message = "Couldn’t scan. Enter the digits instead." }
                    }
                    .toolbar { Button("Cancel") { scanning = false } }
                }
            }
            .sheet(item: $item) { product in
                UnifiedFoodDetailView(foodItem: product, style: .full, isAdding: true) { reviewed in
                    MealBuilderService.shared.addFoodItem(reviewed)
                    dismiss()
                }
            }
            .task(id: searching) {
                guard searching else { return }
                defer { searching = false }
                guard Self.valid(code), ExternalLookupProvider.openFoodFacts.canLookup else { return }
                message = nil
                let service = OpenFoodFactsService.shared
                do {
                    let result = try await service.getProduct(by: code)
                    guard !Task.isCancelled, ExternalLookupProvider.openFoodFacts.canLookup else { return }
                    guard let result else {
                        message = "No product found. Check the number or add the food manually."
                        return
                    }
                    var food = service.convertToFoodSearchResult(result).toFoodItem()
                    food.source = .barcode
                    food.barcodeValue = code
                    item = food
                } catch {
                    message = "Lookup failed. Try again or add the food manually."
                }
            }
        }
    }
}

private struct ProductScanner: UIViewControllerRepresentable {
    let completion: (String?) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(completion) }

    func makeUIViewController(context: Context) -> DataScannerViewController {
        let scanner = DataScannerViewController(recognizedDataTypes: [.barcode(symbologies: [.ean8, .ean13])])
        scanner.delegate = context.coordinator
        do { try scanner.startScanning() }
        catch { Task { @MainActor in completion(nil) } }
        return scanner
    }

    static func dismantleUIViewController(_ scanner: DataScannerViewController, coordinator: Coordinator) {
        scanner.stopScanning()
    }

    func updateUIViewController(_ scanner: DataScannerViewController, context: Context) {}

    @MainActor final class Coordinator: NSObject, DataScannerViewControllerDelegate {
        private var finish: ((String?) -> Void)?
        init(_ completion: @escaping (String?) -> Void) { finish = completion }

        func dataScanner(_ scanner: DataScannerViewController, didAdd addedItems: [RecognizedItem], allItems: [RecognizedItem]) {
            for item in addedItems {
                if case .barcode(let code) = item, let number = code.payloadStringValue {
                    scanner.stopScanning()
                    finish?(number)
                    finish = nil
                    return
                }
            }
        }
    }
}
