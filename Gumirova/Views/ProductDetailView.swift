import SwiftUI

struct ProductDetailView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var showEdit = false
    @State private var showDeleteAlert = false
    let product: Product
    var onEdit: ((Product) -> Void)? = nil
    var onDelete: (() -> Void)? = nil
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    if let imageData = product.imageData, let uiImage = UIImage(data: imageData) {
                        Image(uiImage: uiImage)
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(maxWidth: 220, maxHeight: 220)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                            .padding(.bottom, 8)
                    }
                    Text(product.name)
                        .font(.title)
                        .fontWeight(.bold)
                    HStack {
                        Text(product.brand)
                            .font(.headline)
                            .foregroundColor(.secondary)
                        Spacer()
                        Text(product.size)
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    Divider()
                    Group {
                        HStack {
                            Text("Категорія:")
                            Spacer()
                            Text(product.category)
                                .foregroundColor(.blue)
                        }
                        HStack {
                            Text("Призначення:")
                            Spacer()
                            Text(product.purpose.rawValue)
                                .foregroundColor(.green)
                        }
                        HStack {
                            Text("Поточний залишок:")
                            Spacer()
                            Text("\(product.currentStock) шт")
                        }
                        HStack {
                            Text("Розмір:")
                            Spacer()
                            Text(product.size)
                        }
                        HStack {
                            Text("Ціна закупівлі:")
                            Spacer()
                            Text("\(product.purchasePrice, specifier: "%.2f") грн")
                        }
                        HStack {
                            Text("Ціна продажу:")
                            Spacer()
                            Text("\(product.sellingPrice, specifier: "%.2f") грн")
                        }
                        HStack {
                            Text("Термін придатності:")
                            Spacer()
                            if let expiry = product.expiryDate {
                                Text(DateFormatter.localizedString(from: expiry, dateStyle: .short, timeStyle: .none))
                            } else {
                                Text("Не вказано")
                                    .foregroundColor(.secondary)
                            }
                        }
                        HStack {
                            Text("Постачальник:")
                            Spacer()
                            Text(product.supplier)
                        }
                        if !product.tags.isEmpty {
                            HStack(alignment: .top) {
                                Text("Теги:")
                                Spacer()
                                Text(product.tags.joined(separator: ", "))
                                    .foregroundColor(.purple)
                            }
                        }
                        if let notes = product.notes, !notes.isEmpty {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Нотатки:")
                                Text(notes)
                                    .foregroundColor(.secondary)
                                    .padding(8)
                                    .background(Color(.systemGray6))
                                    .cornerRadius(8)
                            }
                        }
                    }
                    Divider()
                    Text("Додано: " + DateFormatter.localizedString(from: product.dateAdded, dateStyle: .medium, timeStyle: .short))
                        .font(.footnote)
                        .foregroundColor(.secondary)
                    HStack {
                        Button(role: .destructive) {
                            showDeleteAlert = true
                        } label: {
                            Label("Видалити", systemImage: "trash")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.red)
                        Button {
                            showEdit = true
                        } label: {
                            Label("Редагувати", systemImage: "pencil")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                    }
                    .padding(.top)
                }
                .padding()
            }
            .navigationTitle("Деталі товару")
            .navigationBarTitleDisplayMode(.inline)
            .alert("Видалити товар?", isPresented: $showDeleteAlert) {
                Button("Видалити", role: .destructive) {
                    onDelete?()
                    dismiss()
                }
                Button("Скасувати", role: .cancel) {}
            } message: {
                Text("Ця дія незворотна. Якщо товар був проданий, інформація залишиться в історії клієнтів.")
            }
            .sheet(isPresented: $showEdit) {
                AddProductView(
                    productToEdit: product,
                    onSave: { editedProduct in
                        onEdit?(editedProduct)
                        showEdit = false
                        dismiss()
                    }
                )
            }
        }
    }
} 