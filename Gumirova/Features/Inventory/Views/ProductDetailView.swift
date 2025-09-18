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
                    HStack {
                        VStack(alignment: .leading, spacing: 8) {
                            // Замена изображения на иконку
                            Image(systemName: "cube.box")
                                .font(.system(size: 50))
                                .foregroundColor(AppTheme.Colors.primary)
                                .background(AppTheme.Colors.primary.opacity(0.1))
                                .clipShape(RoundedRectangle(cornerRadius: AppTheme.CornerRadius.sm))
                            
                            Text(product.name)
                                .font(.largeTitle)
                                .fontWeight(.bold)
                                .foregroundColor(.primary)
                        }
                        Spacer()
                        Text(product.brandName)
                            .font(.headline)
                            .foregroundColor(.secondary)
                    }
                    Divider()
                    Group {
                        HStack {
                            Text("Категорія:")
                            Spacer()
                            Text(product.category)
                                .foregroundColor(AppTheme.Colors.primary)
                        }
                        HStack {
                            Text("Поточний залишок:")
                            Spacer()
                            Text("\(product.currentStock) шт")
                        }
                        HStack {
                            Text("Мінімальний залишок:")
                            Spacer()
                            Text("\(product.minStock) шт")
                        }
                        HStack {
                            Text("Максимальний залишок:")
                            Spacer()
                            Text("\(product.maxStock) шт")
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
                            Text("Прибуток:")
                            Spacer()
                            Text("\(product.profit, specifier: "%.2f") грн")
                                .foregroundColor(AppTheme.Colors.success)
                        }
                        HStack {
                            Text("Маржа:")
                            Spacer()
                            Text("\(product.profitMargin, specifier: "%.1f")%")
                                .foregroundColor(AppTheme.Colors.primary)
                        }
                        HStack {
                            Text("Статус:")
                            Spacer()
                            Text(product.stockStatusText)
                                .foregroundColor(product.isOutOfStock ? .red : product.isLowStock ? .orange : .green)
                        }
                        HStack {
                            Text("Постачальник:")
                            Spacer()
                            Text(product.supplier)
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
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Створено: " + DateFormatter.localizedString(from: product.createdAt, dateStyle: .medium, timeStyle: .short))
                            .font(.footnote)
                            .foregroundColor(.secondary)
                        Text("Оновлено: " + DateFormatter.localizedString(from: product.updatedAt, dateStyle: .medium, timeStyle: .short))
                        .font(.footnote)
                        .foregroundColor(.secondary)
                    }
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