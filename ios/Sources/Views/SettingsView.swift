import SwiftUI

struct SettingsView: View {
    @Environment(HouseStore.self) private var store
    @State private var showingAddIncome = false
    @State private var showingDeleteConfirm = false
    @State private var remindersEnabled = NotificationService.isEnabled
    @State private var reminderDaysBefore = NotificationService.daysBefore

    var body: some View {
        @Bindable var bindableStore = store

        NavigationStack {
            Form {
                Section("Ingresos mensuales del hogar") {
                    ForEach(store.incomes) { income in
                        HStack {
                            VStack(alignment: .leading) {
                                Text(income.title)
                                Text(income.isRecurring ? "Fijo mensual" : income.month)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Text(AppFormatters.formatEUR(income.amount))
                                .foregroundStyle(AppTheme.emerald)
                                .monospacedDigit()
                        }
                        .swipeActions {
                            Button(role: .destructive) {
                                Task { await store.deleteIncome(id: income.id) }
                            } label: {
                                Label("Eliminar", systemImage: "trash")
                            }
                        }
                    }
                    Button("Añadir ingreso") {
                        showingAddIncome = true
                    }
                }

                Section("Datos y Almacenamiento") {
                    LabeledContent("Modo", value: "100 % Local + iCloud")
                    Button("Borrar todos los datos locales", role: .destructive) {
                        showingDeleteConfirm = true
                    }
                }

                Section("Recordatorios de cobro") {
                    Toggle("Avisar antes de cada cobro", isOn: $remindersEnabled)
                        .onChange(of: remindersEnabled) { _, newValue in
                            Task {
                                let granted = await NotificationService.setEnabled(newValue, expenses: store.fixedExpenses)
                                if newValue && !granted {
                                    remindersEnabled = false
                                }
                            }
                        }
                    if remindersEnabled {
                        Picker("Antelación", selection: $reminderDaysBefore) {
                            Text("1 día antes").tag(1)
                            Text("2 días antes").tag(2)
                            Text("3 días antes").tag(3)
                        }
                        .onChange(of: reminderDaysBefore) { _, newDays in
                            UserDefaults.standard.set(newDays, forKey: NotificationService.daysBeforeKey)
                            Task { await NotificationService.rescheduleIfEnabled(expenses: store.fixedExpenses) }
                        }
                        Text("Notificación local a las 09:30 antes de cada recibo o suscripción.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Section("iCloud (CloudKit)") {
                    Toggle("Sincronización iCloud", isOn: $bindableStore.isCloudSyncEnabled)
                    if store.isSyncingCloud {
                        ProgressView("Sincronizando...")
                    }
                    HStack {
                        Text(store.iCloudStatus)
                            .foregroundStyle(.secondary)
                        Spacer()
                    }
                    Button("Sincronizar ahora") {
                        Task { await store.syncWithCloud() }
                    }
                    .disabled(store.isSyncingCloud)
                    Button {
                        Task { await store.shareActiveList() }
                    } label: {
                        Label("Compartir lista actual con iCloud", systemImage: "person.badge.plus")
                    }
                }

                Section("Información y Privacidad") {
                    if let privacyURL = URL(string: "https://everfolk-studio.github.io/hogaria/privacy.html") {
                        Link("Política de Privacidad", destination: privacyURL)
                    }
                    if let supportURL = URL(string: "https://github.com/EverFolk-Studio/hogaria/issues") {
                        Link("Soporte y Ayuda", destination: supportURL)
                    }
                    if let contactURL = URL(string: "mailto:contact@everfolkstudio.es") {
                        Link("Contacto: contact@everfolkstudio.es", destination: contactURL)
                    }
                }
            }
            .navigationTitle("Ajustes")
            .sheet(isPresented: $showingAddIncome) {
                AddIncomeSheet()
            }
            .confirmationDialog(
                "¿Restablecer todos los datos locales?",
                isPresented: $showingDeleteConfirm,
                titleVisibility: .visible
            ) {
                Button("Borrar todos los datos", role: .destructive) {
                    Task { _ = await store.deleteAccount() }
                }
                Button("Cancelar", role: .cancel) {}
            } message: {
                Text("Se eliminarán todos los gastos fijos, compras e ingresos guardados en este dispositivo.")
            }
        }
    }
}

private struct AddIncomeSheet: View {
    @Environment(HouseStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    @State private var title = ""
    @State private var amountText = ""
    @State private var isRecurring = true

    var body: some View {
        NavigationStack {
            Form {
                TextField("Concepto (ej. Nómina)", text: $title)
                TextField("Importe (€)", text: $amountText)
                    .keyboardType(.decimalPad)
                Toggle("Ingreso fijo mensual", isOn: $isRecurring)
            }
            .navigationTitle("Nuevo ingreso")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") {
                        Task {
                            guard let amount = Double(amountText.replacingOccurrences(of: ",", with: ".")),
                                  let listId = store.activeList?.id else { return }
                            let payload = CreateIncomePayload(
                                listId: listId,
                                title: title.trimmingCharacters(in: .whitespaces),
                                amount: amount,
                                memberId: nil,
                                month: store.selectedMonth,
                                isRecurring: isRecurring
                            )
                            if await store.addIncome(payload) {
                                dismiss()
                            }
                        }
                    }
                    .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty || Double(amountText.replacingOccurrences(of: ",", with: ".")) == nil)
                }
            }
        }
    }
}
