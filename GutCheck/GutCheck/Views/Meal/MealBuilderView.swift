//
//  MealBuilderView.swift
//  GutCheck
//
//  Created on 7/14/25.
//  Updated with Phase 2 Accessibility - February 23, 2026
//

import SwiftUI

struct MealBuilderView: View {
    var mealId: String? = nil

    @Environment(\.dismiss) private var dismiss
    @Environment(AppRouter.self) var router
    @Environment(RefreshManager.self) var refreshManager
    @State private var mealService = MealBuilderService.shared
    @State private var showingConfirmation = false
    @State private var showingDiscard = false
    @State private var showingFoodOptions = false
    @State private var showingPhotoIdentification = false
    @State private var showingWater = false
    @State private var showingBarcode = false
    @State private var showingVoiceLogging = false
    @State private var editingFoodItem: FoodItem?
    @State private var loadError: String?
    @State private var saveFailed = false
    @State private var dietaryRestrictions: [DietaryRestriction]?
    @State private var dietaryProfileFailed = false

    private var dietaryConflicts: [DietaryConflict] {
        guard let restrictions = dietaryRestrictions else { return [] }
        let text = [mealService.mealName] + mealService.currentMeal.flatMap {
            [$0.name] + $0.ingredients + $0.allergens
        }
        return DietaryScreeningService.conflicts(restrictions: restrictions, recordedText: text)
    }

    @ViewBuilder
    private var dietaryReview: some View {
        if dietaryProfileFailed {
            Text("Dietary profile unavailable. Verify ingredients independently.")
                .font(.subheadline)
        } else if dietaryRestrictions == nil {
            ProgressView("Loading dietary profile")
        } else if !dietaryConflicts.isEmpty {
            GutCheckWellnessCard {
                Label("Possible dietary conflicts", systemImage: "exclamationmark.triangle")
                    .font(.headline)
                ForEach(dietaryConflicts) { conflict in
                    Text("\(conflict.restriction.food) · \(conflict.restriction.kind.rawValue)")
                        .font(.subheadline)
                    Text("Recorded match: \(conflict.matchedText)")
                        .font(.caption)
                }
                Text("Verify ingredients before eating. You can still log food you already ate.")
                    .font(.footnote)
            }
        }
        Text("Text matching cannot rule out allergens or other dietary conflicts.")
            .font(.caption)
            .foregroundStyle(.secondary)
    }

    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.verticalSizeClass) private var verticalSize

    private var scrollActions: Bool { typeSize.isAccessibilitySize || verticalSize == .compact }

    private var actionLayout: AnyLayout {
        typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 12)) : AnyLayout(HStackLayout(spacing: 12))
    }

    private func mealSymbol(_ type: MealType) -> String {
        switch type {
        case .breakfast: "sunrise.fill"
        case .lunch: "sun.max.fill"
        case .dinner: "moon.stars.fill"
        case .snack: "carrot.fill"
        case .drink: "cup.and.saucer.fill"
        }
    }

    private var mealDetails: some View {
        // Meal details section
        VStack(spacing: 16) {
            if mealService.currentMeal.isEmpty {
                Text("What did you have?").font(.title3.bold()).accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier(AccessibilityIdentifiers.MealBuilder.emptyState)
            }
            if typeSize.isAccessibilitySize {
                Text("Meal name (optional)").frame(maxWidth: .infinity, alignment: .leading)
            }
            TextField(typeSize.isAccessibilitySize ? "" : "Meal name (optional)", text: $mealService.mealName, axis: .vertical)
                .lineLimit(1...4)
                .font(.body)
                .padding()
                .background(ColorTheme.cardBackground, in: RoundedRectangle(cornerRadius: 16))
                .accessibleFormField(label: "Meal name")
                .accessibilityHint("Leave blank to use an automatic name")
                .accessibilityIdentifier(AccessibilityIdentifiers.MealBuilder.mealNameField)

            VStack(spacing: 12) {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 6) {
                        ForEach(MealType.allCases, id: \.self) { type in
                            let selected = mealService.mealType == type
                            Button {
                                mealService.mealType = type
                                HapticManager.shared.selection()
                            } label: {
                                VStack(spacing: 5) {
                                    Image(systemName: mealSymbol(type)).font(.headline)
                                    Text(type.rawValue.capitalized).font(.caption.weight(.medium)).fixedSize()
                                }
                                .padding(.vertical, 10)
                                .padding(.horizontal, 3)
                                .frame(minWidth: 44, maxWidth: .infinity)
                                .foregroundStyle(selected ? .white : ColorTheme.primaryText)
                                .background(selected ? GutCheckBrand.plum : ColorTheme.cardBackground,
                                            in: RoundedRectangle(cornerRadius: 16))
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(type.rawValue.capitalized)
                            .accessibilityAddTraits(selected ? .isSelected : [])
                        }
                    }
                    Picker("Meal type", selection: $mealService.mealType) {
                        ForEach(MealType.allCases, id: \.self) { type in
                            Text(type.rawValue.capitalized).tag(type)
                        }
                    }
                    .pickerStyle(.menu)
                }
                .accessibilityIdentifier(AccessibilityIdentifiers.MealBuilder.mealTypePicker)

                JournalDateTimePicker(title: "Date & time", selection: $mealService.mealDate)
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(ColorTheme.surface, in: RoundedRectangle(cornerRadius: 12))
                    .accessibilityIdentifier(AccessibilityIdentifiers.MealBuilder.dateTimeButton)
            }
        }
        .padding()
    }

    @State private var saving = false
    @State private var saveAfterReview = false

    private func saveMeal() {
        guard !saving else { return }
        saving = true
        Task {
            defer { saving = false }
            do {
                _ = try await mealService.saveMeal()
                HapticManager.shared.success()
                showingConfirmation = true

                // Announce to VoiceOver
                AccessibilityAnnouncement.announce("Meal saved successfully")
            } catch {
                HapticManager.shared.error()
                saveFailed = true
            }
        }
    }

    private var inputChoices: some View {
        VStack(spacing: 8) {
            Button(action: {
                HapticManager.shared.medium()
                showingPhotoIdentification = true
            }) {
                HStack(spacing: 6) {
                    Image(systemName: "camera.viewfinder")
                    Text("Recognize a meal from a photo")
                        .typography(Typography.button)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(GutCheckBrand.plum)
                .foregroundStyle(.white)
                .clipShape(.rect(cornerRadius: 12))
            }
            .accessibleButton(
                label: "Recognize a meal from a photo",
                hint: "Tap to photograph your plate and identify the foods on it"
            )
            .accessibilityIdentifier("mealBuilder.photoIdentify.button")

            actionLayout {
                // Add food button
                Button(action: {
                    HapticManager.shared.medium()
                    showingFoodOptions = true
                }) {
                    HStack {
                        Image(systemName: "plus.circle.fill")
                        Text("Add Food Item")
                            .typography(Typography.button)
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(ColorTheme.surface)
                    .foregroundStyle(ColorTheme.primaryText)
                    .clipShape(.rect(cornerRadius: 12))
                }
                .accessibleButton(
                    label: "Add Food Item",
                    hint: "Tap to search for and add food items to your meal"
                )
                .accessibilityIdentifier(AccessibilityIdentifiers.MealBuilder.addFoodButton)

                Button(action: {
                    HapticManager.shared.medium()
                    showingVoiceLogging = true
                }) {
                    HStack(spacing: 6) {
                        Image(systemName: "waveform")
                        Text("Use voice")
                            .typography(Typography.button)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(ColorTheme.surface)
                    .foregroundStyle(ColorTheme.primaryText)
                    .clipShape(.rect(cornerRadius: 12))
                }
                .accessibleButton(
                    label: "Use voice",
                    hint: "Tap to describe your meal out loud and have the foods looked up"
                )
                .accessibilityIdentifier("mealBuilder.voiceLog.button")
            }

            actionLayout {
                Button { showingBarcode = true } label: {
                    Label("Barcode", systemImage: "barcode.viewfinder")
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                Button { showingWater = true } label: {
                    Label("Water", systemImage: "drop")
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
            }
            .font(.headline)
            .foregroundStyle(ColorTheme.primary)

        }
        .padding(.horizontal)
    }

    private var mealActions: some View {
        VStack {
            actionLayout {
                // Cancel button
                Button(action: {
                    HapticManager.shared.light()
                    if !mealService.currentMeal.isEmpty {
                        showingDiscard = true
                    } else {
                        dismiss()
                    }
                }) {
                    Text("Cancel")
                        .typography(Typography.button)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(ColorTheme.surface)
                        .foregroundStyle(ColorTheme.primaryText)
                        .clipShape(.rect(cornerRadius: 12))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(ColorTheme.border, lineWidth: 1)
                        )
                }
                .accessibleButton(
                    label: "Cancel",
                    hint: mealService.currentMeal.isEmpty
                        ? "Discard this meal and return to the previous screen"
                        : "Confirm discarding this meal before returning"
                )
                .accessibilityIdentifier(AccessibilityIdentifiers.MealBuilder.cancelButton)

                // Save button
                Button(action: {
                    saveMeal()
                }) {
                    Text("Save Meal")
                        .typography(Typography.button)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(GutCheckBrand.plum)
                        .foregroundStyle(.white)
                        .clipShape(.rect(cornerRadius: 12))
                }
                .disabled(mealService.currentMeal.isEmpty)
                .opacity(mealService.currentMeal.isEmpty ? 0.6 : 1)
                .accessibleButton(
                    label: "Save Meal",
                    hint: mealService.currentMeal.isEmpty
                        ? "Add food items before saving"
                        : "Save this meal to your food diary"
                )
                .accessibilityIdentifier(AccessibilityIdentifiers.MealBuilder.saveButton)

            }
        }
        .padding()
        .background(
            Rectangle()
                .fill(ColorTheme.cardBackground)
                .shadow(color: ColorTheme.shadowColor, radius: 8, x: 0, y: -4)
        )
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                mealDetails
                inputChoices
                VStack(spacing: 16) {
                    if !mealService.currentMeal.isEmpty {
                        ForEach(Array(mealService.currentMeal.enumerated()), id: \.element.id) { index, item in
                            UnifiedFoodItemRow(
                                item: item,
                                style: .mealBuilder,
                                actions: FoodItemActions(
                                    onTap: {
                                        HapticManager.shared.light()
                                        editingFoodItem = item
                                    },
                                    onDelete: {
                                        HapticManager.shared.warning()
                                        mealService.removeFoodItem(item)

                                        // Announce deletion to VoiceOver
                                        AccessibilityAnnouncement.announce("\(item.name) removed from meal")
                                    }
                                )
                            )
                            .padding(.horizontal)
                            .accessibilityIdentifier(AccessibilityIdentifiers.MealBuilder.foodItem(index))
                            Picker("Preparation for \(item.name)", selection: Binding<FoodPreparation?>(
                                get: { mealService.currentMeal.first(where: { $0.id == item.id })?.preparation },
                                set: { preparation in
                                    guard var updated = mealService.currentMeal.first(where: { $0.id == item.id }) else { return }
                                    updated.preparation = preparation
                                    mealService.updateFoodItem(updated)
                                }
                            )) {
                                Text("Not specified").tag(nil as FoodPreparation?)
                                ForEach(FoodPreparation.allCases) { preparation in
                                    Text(preparation.rawValue).tag(Optional(preparation))
                                }
                            }
                            .font(.subheadline)
                            .padding(.horizontal)
                        }
                    }

                    if !mealService.currentMeal.isEmpty {
                        dietaryReview.padding(.horizontal)
                        NutritionSummaryCard(nutrition: mealService.totalNutrition)
                            .padding(.horizontal)
                            .accessibilityIdentifier(AccessibilityIdentifiers.MealBuilder.nutritionSummary)
                        Text("Review ingredients and known restrictions. GutCheck can’t predict how you’ll feel after a meal.")
                            .font(.footnote)
                            .padding(.horizontal)
                    }
                    TextField("Add a note (optional)", text: $mealService.notes, axis: .vertical)
                        .lineLimit(2...6)
                        .padding()
                        .background(ColorTheme.cardBackground, in: RoundedRectangle(cornerRadius: 16))
                        .padding(.horizontal)
                        .accessibilityLabel("Notes")
                        .accessibilityIdentifier(AccessibilityIdentifiers.MealBuilder.notesField)
                }
                .padding(.bottom)
                if scrollActions { mealActions }
            }
            .scrollDismissesKeyboard(.interactively)
            if !scrollActions { mealActions }
        }
        .background(ColorTheme.background)
        .disabled(saving)
        .navigationTitle(mealId == nil ? "Food and drink" : "Edit meal")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            if let id = mealId {
                do {
                    try await mealService.loadMeal(id: id)
                } catch {
                    loadError = error.localizedDescription
                }
            }
            do {
                dietaryRestrictions = try await LocalStorageService.shared.retrievePrivateData(
                    type: "dietaryProfile", id: LocalUserService.currentProfileId,
                    as: [DietaryRestriction].self
                ) ?? []
                dietaryProfileFailed = false
            } catch {
                dietaryRestrictions = nil
                dietaryProfileFailed = true
            }
        }
        .alert("Failed to Load Meal", isPresented: .constant(loadError != nil)) {
            Button("OK") { loadError = nil; dismiss() }
        } message: {
            Text(loadError ?? "")
        }
        .sheet(isPresented: $showingFoodOptions) {
            NavigationStack {
                FoodSearchView { foodItem in
                    MealBuilderService.shared.addFoodItem(foodItem)
                    showingFoodOptions = false
                }
                .environment(router)
            }
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showingWater) { AddWaterView() }
        .sheet(isPresented: $showingBarcode) {
            BarcodeEntryView { showingFoodOptions = true }
        }
        .sheet(isPresented: $showingPhotoIdentification, onDismiss: {
            if saveAfterReview {
                saveAfterReview = false
                saveMeal()
            }
        }) {
            // Declining or failing identification opens search, so the flow
            // always ends somewhere the person can finish logging.
            PhotoFoodLoggingView(restrictions: $dietaryRestrictions, profileFailed: $dietaryProfileFailed,
                                 saveAfterReview: $saveAfterReview, newMeal: mealId == nil) {
                showingFoodOptions = true
            }
        }
        .sheet(isPresented: $showingVoiceLogging) {
            // Same fallback as the photo flow: every dead end opens search.
            VoiceMealLoggingView {
                showingFoodOptions = true
            }
        }
        .sheet(item: $editingFoodItem) { foodItem in
            UnifiedFoodDetailView(
                foodItem: foodItem,
                style: .full,
                onUpdate: { updatedItem in
                    mealService.updateFoodItem(updatedItem)
                    editingFoodItem = nil
                }
            )
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
        }
        .alert("Discard Meal?", isPresented: $showingDiscard) {
            Button("Cancel", role: .cancel) { }
            Button("Discard", role: .destructive) {
                dismiss()
            }
        } message: {
            Text("Are you sure you want to discard this meal? All food items will be lost.")
        }
        .alert("Couldn’t save meal", isPresented: $saveFailed) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Your draft is still here. Review the meal and try again.")
        }
        .alert("Meal Saved", isPresented: $showingConfirmation) {
            Button("OK") { dismiss() }
        } message: {
            Text("Your meal has been successfully saved.")
        }
        // Clearing happens here rather than in saveMeal() or in the OK handler.
        // saveMeal() emptied the form while the sheet was still on screen, so
        // the confirmation appeared over a blank meal and read as a failure;
        // clearing on OK still let that blank frame show before the sheet
        // finished closing. By onDisappear the sheet is gone, so the emptied
        // form is never visible either way.
        .onDisappear {
            mealService.clearMeal()
        }
    }

}

struct NutritionSummaryCard: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    private var layout: AnyLayout {
        typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 8)) : AnyLayout(HStackLayout(spacing: 16))
    }
    let nutrition: NutritionInfo

    var body: some View {
        VStack(spacing: 12) {
            // Header
            layout {
                Text("Recorded nutrition")
                    .typography(Typography.headline)
                    .foregroundStyle(ColorTheme.primaryText)

                Spacer()

                Text(nutrition.calories.map { "\($0) calories" } ?? "Calories unknown")
                    .typography(Typography.headline)
                    .foregroundStyle(ColorTheme.primary)
            }

            Divider()

            // Macros
            layout {
                NutrientLabel(name: "Protein", value: nutrition.protein, unit: "g")
                NutrientLabel(name: "Carbs", value: nutrition.carbs, unit: "g")
                NutrientLabel(name: "Fat", value: nutrition.fat, unit: "g")
            }
        }
        .padding()
        .background(ColorTheme.cardBackground)
        .clipShape(.rect(cornerRadius: 12))
        .shadow(color: ColorTheme.shadowColor, radius: 4, x: 0, y: 2)
        .accessibilityElement(children: .combine)
    }
}

struct NutrientLabel: View {
    let name: String
    let value: Double?
    let unit: String

    var body: some View {
        VStack(spacing: 4) {
            Text(name)
                .typography(Typography.caption)
                .foregroundStyle(ColorTheme.secondaryText)

            Text(value.map { "\($0.formatted(.number.precision(.fractionLength(1)))) \(unit)" } ?? "Unknown")
                .typography(Typography.headline)
                .foregroundStyle(ColorTheme.primaryText)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }
}


// Preview
#Preview {
    NavigationStack {
        MealBuilderView()
    }
}
