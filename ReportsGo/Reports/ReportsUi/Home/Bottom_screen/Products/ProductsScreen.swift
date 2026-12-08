import SwiftUI

struct ProductsScreen: View {
    @EnvironmentObject var productsViewModel: ProductsViewModel
    @State private var showingAddProduct = false
    @State private var showingProfile: Bool = false
    @State private var productToEdit: Product?

    var body: some View {
        VStack(spacing: 8) {
            NavigationView {
                ScrollView {
                    LazyVGrid(
                        columns: [
                            GridItem(.flexible(), spacing: 10),
                            GridItem(.flexible(), spacing: 10),
                        ],
                        spacing: 0
                    ) {
                        ForEach(productsViewModel.products) { product in
                            ProductItem(product: product)
                                .onTapGesture {
                                    productToEdit = product
                                }
                        }
                    }.padding(.horizontal, 10)
                }
                .navigationTitle("Productos")
                .navigationBarItems(
                    trailing: HStack(spacing: 24) {
                        Button {
                            showingProfile = true
                        } label: {
                            Image(systemName: "person.crop.circle")
                        }

                        Button {
                            showingAddProduct = true
                        } label: {
                            Image(systemName: "plus")
                        }
                    }
                )
                .onAppear {
                    getProducts()
                }
                .sheet(isPresented: $showingAddProduct, onDismiss: getProducts) {
                    ProductFormScreen()
                        .environmentObject(productsViewModel)
                }
                .sheet(item: $productToEdit, onDismiss: getProducts) { product in
                    ProductFormScreen(productToEdit: product)
                        .environmentObject(productsViewModel)
                }
                .sheet(isPresented: $showingProfile) {
                    ProfileScreen()
                }.overlay {
                    if productsViewModel.isLoading {
                        LoadingView()
                    }
                }
            }
        }
    }

    private func getProducts() {
        Task {
            await productsViewModel.getProducts()
        }
    }
}
