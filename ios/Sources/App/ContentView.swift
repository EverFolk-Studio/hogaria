import SwiftUI

struct ContentView: View {
    @Environment(HouseStore.self) private var store
    @State private var selectedTab: Int = UserDefaults.standard.integer(forKey: "demoTab")
    @State private var showingSettings = false

    var body: some View {
        @Bindable var bindableStore = store

        VStack(spacing: 0) {
                HStack(spacing: 10) {
                    if !store.lists.isEmpty {
                        Picker("Lista", selection: $bindableStore.selectedListId) {
                            ForEach(store.lists) { list in
                                Label(list.displayTitle(for: store.currentUser?.id), systemImage: list.appScope.systemImage)
                                    .tag(Optional(list.id))
                            }
                        }
                        .pickerStyle(.menu)
                        .onChange(of: store.selectedListId) { _, _ in
                            Task { await store.refreshAll() }
                        }
                    }

                    Spacer()

                    Button {
                        Task { await store.shareActiveList() }
                    } label: {
                        Image(systemName: "person.badge.plus")
                            .font(.subheadline.weight(.semibold))
                    }
                    .accessibilityLabel("Compartir lista con iCloud")

                    Button {
                        showingSettings = true
                    } label: {
                        Image(systemName: "gearshape.fill")
                            .font(.subheadline.weight(.semibold))
                    }
                    .accessibilityLabel("Ingresos y Ajustes")
                }
                .padding(.horizontal)
                .padding(.vertical, 8)
                .background(.bar)

                TabView(selection: $selectedTab) {
                        DashboardView()
                            .tabItem {
                                Label("Resumen", systemImage: "house.fill")
                            }
                            .tag(0)

                        FixedLoansView()
                            .tabItem {
                                Label("Fijos", systemImage: "building.columns.fill")
                            }
                            .tag(1)

                        ExpensesView()
                            .tabItem {
                                Label("Compras", systemImage: "cart.fill")
                            }
                            .tag(2)

                        CategoriesAnalyticsView()
                            .tabItem {
                                Label("Análisis", systemImage: "chart.pie.fill")
                            }
                            .tag(3)
                    }
                .tint(AppTheme.accent(for: store.selectedScope))
                }
        .fontDesign(.rounded)
        .sheet(item: $bindableStore.shareSheetItem) { item in
            CloudSharingSheet(share: item.share, container: item.container)
        }
        .sheet(isPresented: $showingSettings) {
            SettingsView()
        }
        .alert("Compartir con iCloud", isPresented: Binding(
            get: { store.shareErrorMessage != nil },
            set: { if !$0 { store.shareErrorMessage = nil } }
        )) {
            Button("Aceptar", role: .cancel) { store.shareErrorMessage = nil }
        } message: {
            Text(store.shareErrorMessage ?? "")
        }
        .onReceive(NotificationCenter.default.publisher(for: .hogariaDidAcceptCloudKitShare)) { _ in
            Task { await store.reloadSharedLists() }
        }
        .task {
            await store.restoreSession()
        }
    }
}
