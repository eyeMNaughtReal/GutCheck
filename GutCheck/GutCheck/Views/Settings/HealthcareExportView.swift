//
//  HealthcareExportView.swift
//  GutCheck
//
//  View for healthcare professionals to configure and generate health data export reports.
//  Allows customization of export options, date ranges, and data types to include.
//
//  Created by Mark Conley on 8/11/25.
//

import SwiftUI
import UniformTypeIdentifiers

struct HealthcareExportView: View {
    @State private var exportService = HealthcareExportService.shared
    @State private var exportOptions = ExportOptions.default
    @State private var showingExportOptions = false
    @State private var showingShareSheet = false
    @State private var exportData: Data?
    @State private var localUser = LocalUserService.shared
    @State private var exportTask: Task<Void, Never>?
    @State private var showingError = false
    @State private var errorMessage = ""
    
    // Date range picker states
    @State private var startDate = Calendar.current.date(byAdding: .month, value: -3, to: Date.now) ?? Date.now
    @State private var endDate = Date.now
    
    var body: some View {
        ScrollView {
                VStack(spacing: 24) {
                    // Header
                    headerSection
                    
                    // Export Options
                    exportOptionsSection
                    
                    // Data Preview
                    dataPreviewSection
                    
                    // Export Button
                    exportButtonSection
                    
                    // Instructions
                    instructionsSection
                }
                .padding()
            }
            .scrollContentBackground(.hidden)
            .background(ColorTheme.background)
            .navigationTitle("Healthcare Export")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Export") {
                        showingExportOptions = true
                    }
                    .disabled(exportService.isExporting)
                }
            }
            .sheet(isPresented: $showingExportOptions) {
                ExportOptionsSheet(
                    options: $exportOptions,
                    startDate: $startDate,
                    endDate: $endDate
                )
            }
            .sheet(isPresented: $showingShareSheet, onDismiss: { exportData = nil }) {
                if let data = exportData {
                    ShareSheet(activityItems: [data])
                }
            }
            .onChange(of: localUser.eraseGeneration) { _, _ in
                exportTask?.cancel()
                exportData = nil
                showingShareSheet = false
            }
            .onDisappear {
                exportTask?.cancel()
                exportData = nil
            }
            .alert("Export Error", isPresented: $showingError) {
                Button("OK") { }
            } message: {
                Text(errorMessage)
            }
    }
    
    // MARK: - Header Section
    
    private var headerSection: some View {
        VStack(spacing: 16) {
            Image(systemName: "heart.text.square")
                .font(.system(size: 48))
                .foregroundStyle(.blue)
            
            Text("Healthcare Professional Export")
                .typography(Typography.title2)
                .fontWeight(.bold)
                .multilineTextAlignment(.center)
            
            Text("Generate comprehensive health reports for medical professionals, nutritionists, and healthcare providers.")
                .typography(Typography.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding()
        .background(Color(.systemGray6))
        .clipShape(.rect(cornerRadius: 12))
    }
    
    // MARK: - Export Options Section
    
    private var exportOptionsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Export Configuration")
                .typography(Typography.headline)
                .fontWeight(.semibold)
            
            VStack(spacing: 12) {
                HStack {
                    Text("Date Range:")
                        .fontWeight(.medium)
                    Spacer()
                    Text("\(startDate.formatted(date: .abbreviated, time: .omitted)) - \(endDate.formatted(date: .abbreviated, time: .omitted))")
                        .foregroundStyle(.secondary)
                }
                
                HStack {
                    Text("Format:")
                        .fontWeight(.medium)
                    Spacer()
                    Text(exportOptions.format.displayName)
                        .foregroundStyle(.secondary)
                }
                
                HStack {
                    Text("Include private notes:")
                        .fontWeight(.medium)
                    Spacer()
                    Text(exportOptions.includePrivateData && !exportOptions.anonymizeData && exportOptions.format != .summary ? "Yes" : "No")
                        .foregroundStyle(.secondary)
                }
            }
            .padding()
            .background(Color(.systemBackground))
            .clipShape(.rect(cornerRadius: 8))
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(Color(.systemGray4), lineWidth: 1)
            )
        }
    }
    
    // MARK: - Data Preview Section
    
    private var dataPreviewSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Data Preview")
                .typography(Typography.headline)
                .fontWeight(.semibold)
            
            VStack(spacing: 12) {
                DataPreviewRow(
                    title: "Meals",
                    count: "\(exportOptions.includeMealData ? "Included" : "Excluded")",
                    icon: "fork.knife",
                    color: exportOptions.includeMealData ? .green : .gray
                )
                
                DataPreviewRow(
                    title: "Bowel and digestive symptoms",
                    count: "\(exportOptions.includeSymptomData ? "Included" : "Excluded")",
                    icon: "heart.text.square",
                    color: exportOptions.includeSymptomData ? .green : .gray
                )
                
                DataPreviewRow(
                    title: "Medications and recorded doses",
                    count: "\(exportOptions.includeMedicationData ? "Included" : "Excluded")",
                    icon: "pills",
                    color: exportOptions.includeMedicationData ? .green : .gray
                )
                
                DataPreviewRow(
                    title: "Recorded nutrient totals",
                    count: "\(exportOptions.includeNutritionData ? "Included" : "Excluded")",
                    icon: "chart.bar",
                    color: exportOptions.includeNutritionData ? .green : .gray
                )
                DataPreviewRow(title: "Current conditions and restrictions", count: exportOptions.includeProfileContext ? "Included" : "Excluded", icon: "person.text.rectangle", color: exportOptions.includeProfileContext ? .green : .gray)
                DataPreviewRow(title: "Dietary adjustments", count: exportOptions.includeDietaryAdjustments ? "Included" : "Excluded", icon: "calendar.badge.checkmark", color: exportOptions.includeDietaryAdjustments ? .green : .gray)
            }
            .padding()
            .background(Color(.systemBackground))
            .clipShape(.rect(cornerRadius: 8))
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(Color(.systemGray4), lineWidth: 1)
            )
        }
    }
    
    // MARK: - Export Button Section
    
    private var exportButtonSection: some View {
        VStack(spacing: 16) {
            if exportService.isExporting {
                VStack(spacing: 12) {
                    ProgressView(value: exportService.exportProgress)
                        .progressViewStyle(LinearProgressViewStyle())
                    
                    Text("Generating Report...")
                        .typography(Typography.caption)
                        .foregroundStyle(.secondary)
                }
            } else {
                Button(action: generateExport) {
                    HStack {
                        Image(systemName: "square.and.arrow.up")
                        Text("Generate Healthcare Report")
                    }
                    .typography(Typography.headline)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.blue)
                    .clipShape(.rect(cornerRadius: 12))
                }
                .disabled(exportService.isExporting)
            }
        }
    }
    
    // MARK: - Instructions Section
    
    private var instructionsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Instructions for Healthcare Professionals")
                .typography(Typography.headline)
                .fontWeight(.semibold)
            
            VStack(alignment: .leading, spacing: 12) {
                InstructionRow(
                    number: "1",
                    text: "Review the export configuration to ensure all relevant data types are included."
                )
                
                InstructionRow(
                    number: "2",
                    text: "Set the appropriate date range for the health assessment period."
                )
                
                InstructionRow(
                    number: "3",
                    text: "Choose your preferred export format (PDF recommended for medical records)."
                )
                
                InstructionRow(
                    number: "4",
                    text: "Generate the report and share it with the patient's healthcare team."
                )
                
                InstructionRow(
                    number: "5",
                    text: "Use the data to correlate with medical testing and provide informed recommendations."
                )
            }
            .padding()
            .background(Color(.systemBackground))
            .clipShape(.rect(cornerRadius: 8))
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(Color(.systemGray4), lineWidth: 1)
            )
        }
    }
    
    // MARK: - Actions
    
    private func generateExport() {
        guard !exportService.isExporting, !localUser.isLoading else { return }
        let calendar = Calendar.current
        let start = calendar.startOfDay(for: startDate)
        guard let nextDay = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: endDate)),
              start <= endDate, start <= Date.now else {
            errorMessage = "Choose a valid start and end date."
            showingError = true
            return
        }
        let end = min(Date.now, nextDay.addingTimeInterval(-0.001))
        guard start <= end else { return }
        exportOptions = ExportOptions(
            dateRange: start...end,
            includePrivateData: exportOptions.includePrivateData,
            includeNutritionData: exportOptions.includeNutritionData,
            includeSymptomData: exportOptions.includeSymptomData,
            includeMedicationData: exportOptions.includeMedicationData,
            includeMealData: exportOptions.includeMealData,
            format: exportOptions.format,
            anonymizeData: exportOptions.anonymizeData,
            includeProfileContext: exportOptions.includeProfileContext,
            includeDietaryAdjustments: exportOptions.includeDietaryAdjustments
        )
        
        let generation = localUser.eraseGeneration
        let options = exportOptions
        exportTask?.cancel()
        exportTask = Task {
            do {
                let data = try await exportService.exportHealthData(options: options)
                await MainActor.run {
                    guard !Task.isCancelled, generation == localUser.eraseGeneration, !localUser.isLoading else { return }
                    exportData = data
                    showingShareSheet = true
                }
            } catch {
                await MainActor.run {
                    guard !Task.isCancelled, generation == localUser.eraseGeneration else { return }
                    if let exportError = error as? ExportError {
                        errorMessage = exportError.errorDescription ?? error.localizedDescription
                        showingError = true
                    } else {
                        errorMessage = error.localizedDescription
                        showingError = true
                    }
                }
            }
        }
    }
}

// MARK: - Supporting Views

struct DataPreviewRow: View {
    let title: String
    let count: String
    let icon: String
    let color: Color
    
    var body: some View {
        HStack {
            Image(systemName: icon)
                .foregroundStyle(color)
                .frame(width: 24)
            
            Text(title)
                .fontWeight(.medium)
            
            Spacer()
            
            Text(count)
                .typography(Typography.caption)
                .foregroundStyle(.secondary)
        }
    }
}

struct InstructionRow: View {
    let number: String
    let text: String
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text(number)
                .typography(Typography.caption)
                .fontWeight(.bold)
                .foregroundStyle(.white)
                .frame(width: 20, height: 20)
                .background(Color.blue)
                .clipShape(Circle())
            
            Text(text)
                .typography(Typography.body)
                .foregroundStyle(.primary)
        }
    }
}

struct ExportOptionsSheet: View {
    @Binding var options: ExportOptions
    @Binding var startDate: Date
    @Binding var endDate: Date
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Date Range") {
                    DatePicker("Start Date", selection: $startDate, displayedComponents: .date)
                    DatePicker("End Date", selection: $endDate, displayedComponents: .date)
                }
                
                Section("Data Types") {
                    Toggle("Include Meals", isOn: $options.includeMealData)
                    Toggle("Include bowel records, symptoms and check-ins", isOn: $options.includeSymptomData)
                    Toggle("Include listed medications and recorded doses", isOn: $options.includeMedicationData)
                    Toggle("Include recorded nutrient totals", isOn: $options.includeNutritionData)
                    Toggle("Include current conditions and restrictions", isOn: $options.includeProfileContext)
                    Toggle("Include dietary adjustment observations", isOn: $options.includeDietaryAdjustments)
                }
                
                Section("Export Settings") {
                    Picker("Format", selection: $options.format) {
                        ForEach([ExportFormat.pdf, .csv, .json, .summary], id: \.self) { format in
                            Text(format.displayName).tag(format)
                        }
                    }
                    
                    Toggle("Include private notes", isOn: $options.includePrivateData)
                        .disabled(options.anonymizeData || options.format == .summary)
                    Toggle("Omit notes and direct identifiers", isOn: $options.anonymizeData)
                }
                
                Section("Privacy Note") {
                    Text("Direct profile identifiers are always omitted. Selected food, medication and symptom records are sensitive even without notes; dates and names may identify you. Summary format omits individual entries and notes. Only share with someone you trust.")
                        .typography(Typography.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Export Options")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
}

struct ShareSheet: UIViewControllerRepresentable {
    let activityItems: [Any]
    
    func makeUIViewController(context: Context) -> UIActivityViewController {
        let controller = UIActivityViewController(
            activityItems: activityItems,
            applicationActivities: nil
        )
        return controller
    }
    
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

// MARK: - Extensions

extension ExportFormat {
    var displayName: String {
        switch self {
        case .pdf:
            return "PDF Report"
        case .csv:
            return "CSV Data"
        case .json:
            return "JSON Data"
        case .summary:
            return "Summary Report"
        }
    }
}

#Preview {
    HealthcareExportView()
}
