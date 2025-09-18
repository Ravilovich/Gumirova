import SwiftUI
import PhotosUI

// MARK: - Image Picker
struct ImagePicker: UIViewControllerRepresentable {
    @Binding var selectedImage: UIImage?
    @Environment(\.dismiss) private var dismiss
    
    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.delegate = context.coordinator
        picker.sourceType = .photoLibrary
        picker.allowsEditing = true
        return picker
    }
    
    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}
    
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: ImagePicker
        
        init(_ parent: ImagePicker) {
            self.parent = parent
        }
        
        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
            if let editedImage = info[.editedImage] as? UIImage {
                parent.selectedImage = editedImage
            } else if let originalImage = info[.originalImage] as? UIImage {
                parent.selectedImage = originalImage
            }
            parent.dismiss()
        }
        
        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.dismiss()
        }
    }
}

// MARK: - Photo Picker (iOS 14+)
struct PhotoPicker: UIViewControllerRepresentable {
    @Binding var selectedImage: UIImage?
    @Environment(\.dismiss) private var dismiss
    
    func makeUIViewController(context: Context) -> PHPickerViewController {
        var configuration = PHPickerConfiguration()
        configuration.filter = .images
        configuration.selectionLimit = 1
        configuration.preferredAssetRepresentationMode = .current
        
        let picker = PHPickerViewController(configuration: configuration)
        picker.delegate = context.coordinator
        return picker
    }
    
    func updateUIViewController(_ uiViewController: PHPickerViewController, context: Context) {}
    
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    class Coordinator: NSObject, PHPickerViewControllerDelegate {
        let parent: PhotoPicker
        
        init(_ parent: PhotoPicker) {
            self.parent = parent
        }
        
        func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
            parent.dismiss()
            
            guard let provider = results.first?.itemProvider else { return }
            
            if provider.canLoadObject(ofClass: UIImage.self) {
                provider.loadObject(ofClass: UIImage.self) { image, _ in
                    DispatchQueue.main.async {
                        self.parent.selectedImage = image as? UIImage
                    }
                }
            }
        }
    }
}

// MARK: - Camera Picker
struct CameraPicker: UIViewControllerRepresentable {
    @Binding var selectedImage: UIImage?
    @Environment(\.dismiss) private var dismiss
    
    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.delegate = context.coordinator
        picker.sourceType = .camera
        picker.allowsEditing = true
        return picker
    }
    
    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}
    
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: CameraPicker
        
        init(_ parent: CameraPicker) {
            self.parent = parent
        }
        
        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
            if let editedImage = info[.editedImage] as? UIImage {
                parent.selectedImage = editedImage
            } else if let originalImage = info[.originalImage] as? UIImage {
                parent.selectedImage = originalImage
            }
            parent.dismiss()
        }
        
        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.dismiss()
        }
    }
}

// MARK: - Image Selection View
struct ImageSelectionView: View {
    @Binding var selectedImage: UIImage?
    @State private var showingImagePicker = false
    @State private var showingActionSheet = false
    @State private var showingCamera = false
    
    let title: String
    let placeholder: String
    let size: CGFloat
    
    init(
        title: String = "Фото",
        placeholder: String = "Додати фото",
        selectedImage: Binding<UIImage?>,
        size: CGFloat = 100
    ) {
        self.title = title
        self.placeholder = placeholder
        self._selectedImage = selectedImage
        self.size = size
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.subheadline)
                .fontWeight(.medium)
                .foregroundColor(.primary)
            
            Button(action: {
                showingActionSheet = true
            }) {
                ZStack {
                    if let image = selectedImage {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFill()
                            .frame(width: size, height: size)
                            .clipShape(Circle())
                            .overlay(Circle().stroke(Color.blue.opacity(0.3), lineWidth: 2))
                    } else {
                        Circle()
                            .fill(Color(.systemGray6))
                            .frame(width: size, height: size)
                            .overlay(
                                VStack(spacing: 4) {
                                    Image(systemName: "camera.fill")
                                        .font(.system(size: size * 0.3))
                                        .foregroundColor(.blue)
                                    Text(placeholder)
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                            )
                    }
                    
                    // Edit overlay
                    if selectedImage != nil {
                        VStack {
                            HStack {
                                Spacer()
                                Circle()
                                    .fill(Color.blue)
                                    .frame(width: 24, height: 24)
                                    .overlay(
                                        Image(systemName: "pencil")
                                            .font(.system(size: 12, weight: .medium))
                                            .foregroundColor(.white)
                                    )
                            }
                            Spacer()
                        }
                        .padding(4)
                    }
                }
            }
            .buttonStyle(PlainButtonStyle())
        }
        .actionSheet(isPresented: $showingActionSheet) {
            ActionSheet(
                title: Text("Виберіть фото"),
                buttons: [
                    .default(Text("Камера")) {
                        showingCamera = true
                    },
                    .default(Text("Галерея")) {
                        showingImagePicker = true
                    },
                    .destructive(Text("Видалити")) {
                        selectedImage = nil
                    },
                    .cancel()
                ]
            )
        }
        .sheet(isPresented: $showingImagePicker) {
            if #available(iOS 14.0, *) {
                PhotoPicker(selectedImage: $selectedImage)
            } else {
                ImagePicker(selectedImage: $selectedImage)
            }
        }
        .sheet(isPresented: $showingCamera) {
            CameraPicker(selectedImage: $selectedImage)
        }
    }
}

// MARK: - Image Display View
struct ImageDisplayView: View {
    let image: UIImage?
    let size: CGFloat
    let cornerRadius: CGFloat
    let placeholder: String
    
    init(
        image: UIImage?,
        size: CGFloat = 100,
        cornerRadius: CGFloat = 12,
        placeholder: String = "Немає фото"
    ) {
        self.image = image
        self.size = size
        self.cornerRadius = cornerRadius
        self.placeholder = placeholder
    }
    
    var body: some View {
        Group {
            if let image = image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: size, height: size)
                    .clipShape(RoundedRectangle(cornerRadius: cornerRadius))
            } else {
                RoundedRectangle(cornerRadius: cornerRadius)
                    .fill(Color(.systemGray6))
                    .frame(width: size, height: size)
                    .overlay(
                        VStack(spacing: 8) {
                            Image(systemName: "photo")
                                .font(.system(size: size * 0.3))
                                .foregroundColor(.gray)
                            Text(placeholder)
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    )
            }
        }
    }
}

// MARK: - Image Compression Utility
struct ImageCompressionUtility {
    static func compressImage(_ image: UIImage, maxSize: Int = 1024 * 1024) -> UIImage? {
        var compression: CGFloat = 1.0
        var data = image.jpegData(compressionQuality: compression)
        
        while data?.count ?? 0 > maxSize && compression > 0.1 {
            compression -= 0.1
            data = image.jpegData(compressionQuality: compression)
        }
        
        return data.flatMap { UIImage(data: $0) }
    }
    
    static func resizeImage(_ image: UIImage, targetSize: CGSize) -> UIImage? {
        let renderer = UIGraphicsImageRenderer(size: targetSize)
        return renderer.image { context in
            image.draw(in: CGRect(origin: .zero, size: targetSize))
        }
    }
    
    static func compressAndResizeImage(_ image: UIImage, targetSize: CGSize, maxSize: Int = 1024 * 1024) -> UIImage? {
        guard let resizedImage = resizeImage(image, targetSize: targetSize) else { return nil }
        return compressImage(resizedImage, maxSize: maxSize)
    }
}

// MARK: - Image Cache
// Удалено - теперь используется отдельный файл ImageCache.swift

// MARK: - Async Image Loader
struct AsyncImageLoader: View {
    let url: URL?
    let placeholder: String
    let size: CGFloat
    
    @State private var image: UIImage?
    @State private var isLoading = false
    
    init(url: URL?, placeholder: String = "Завантаження...", size: CGFloat = 100) {
        self.url = url
        self.placeholder = placeholder
        self.size = size
    }
    
    var body: some View {
        Group {
            if let image = image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: size, height: size)
                    .clipShape(Circle())
            } else if isLoading {
                SwiftUI.ProgressView()
                    .frame(width: size, height: size)
            } else {
                Circle()
                    .fill(Color(.systemGray6))
                    .frame(width: size, height: size)
                    .overlay(
                        VStack(spacing: 4) {
                            Image(systemName: "photo")
                                .font(.system(size: size * 0.3))
                                .foregroundColor(.gray)
                            Text(placeholder)
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    )
            }
        }
        .onAppear {
            loadImage()
        }
    }
    
    private func loadImage() {
        guard let url = url else { return }
        
        // Check cache first
        if let cachedImage = ImageCache.shared.getImage(forKey: url.absoluteString) {
            self.image = cachedImage
            return
        }
        
        isLoading = true
        
        URLSession.shared.dataTask(with: url) { data, response, error in
            DispatchQueue.main.async {
                isLoading = false
                
                if let data = data, let downloadedImage = UIImage(data: data) {
                    // Cache the image
                    ImageCache.shared.setImage(downloadedImage, forKey: url.absoluteString)
                    self.image = downloadedImage
                }
            }
        }.resume()
    }
}

// MARK: - Preview
#Preview {
    VStack(spacing: 20) {
        ImageSelectionView(
            title: "Фото профілю",
            selectedImage: .constant(nil)
        )
        
        ImageDisplayView(
            image: nil,
            size: 80,
            cornerRadius: 8
        )
        
        AsyncImageLoader(
            url: URL(string: "https://example.com/image.jpg"),
            size: 60
        )
    }
    .padding()
}
