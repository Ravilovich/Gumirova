import UIKit
import Foundation

// MARK: - Image Cache
class ImageCache {
    static let shared = ImageCache()
    
    private let cache = NSCache<NSString, UIImage>()
    private let fileManager = FileManager.default
    private let cacheDirectory: URL
    private let maxMemoryCost = 50 * 1024 * 1024 // 50 MB
    private let maxDiskSize = 100 * 1024 * 1024 // 100 MB
    
    private init() {
        // Настройка кэша в памяти
        cache.totalCostLimit = maxMemoryCost
        cache.countLimit = 100
        
        // Создаем директорию для кэша на диске
        let documentsPath = fileManager.urls(for: .documentDirectory, in: .userDomainMask)[0]
        cacheDirectory = documentsPath.appendingPathComponent("ImageCache")
        
        try? fileManager.createDirectory(at: cacheDirectory, withIntermediateDirectories: true)
        
        // Очищаем старые файлы при запуске
        cleanupOldFiles()
        
        // Подписываемся на уведомления о нехватке памяти
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleMemoryWarning),
            name: UIApplication.didReceiveMemoryWarningNotification,
            object: nil
        )
    }
    
    // MARK: - Public Methods
    func setImage(_ image: UIImage, forKey key: String) {
        let nsKey = NSString(string: key)
        
        // Сохраняем в память
        cache.setObject(image, forKey: nsKey)
        
        // Сохраняем на диск
        saveImageToDisk(image, forKey: key)
    }
    
    func getImage(forKey key: String) -> UIImage? {
        let nsKey = NSString(string: key)
        
        // Сначала проверяем память
        if let cachedImage = cache.object(forKey: nsKey) {
            return cachedImage
        }
        
        // Если нет в памяти, загружаем с диска
        if let diskImage = loadImageFromDisk(forKey: key) {
            // Возвращаем в память
            cache.setObject(diskImage, forKey: nsKey)
            return diskImage
        }
        
        return nil
    }
    
    func removeImage(forKey key: String) {
        let nsKey = NSString(string: key)
        cache.removeObject(forKey: nsKey)
        
        // Удаляем с диска
        let fileURL = cacheDirectory.appendingPathComponent(key)
        try? fileManager.removeItem(at: fileURL)
    }
    
    func clearCache() {
        cache.removeAllObjects()
        
        // Очищаем диск
        try? fileManager.removeItem(at: cacheDirectory)
        try? fileManager.createDirectory(at: cacheDirectory, withIntermediateDirectories: true)
    }
    
    func getCacheSize() -> (memory: Int, disk: Int) {
        let memorySize = cache.totalCostLimit
        let diskSize = getDiskCacheSize()
        return (memorySize, diskSize)
    }
    
    // MARK: - Private Methods
    private func saveImageToDisk(_ image: UIImage, forKey key: String) {
        guard let data = image.jpegData(compressionQuality: 0.8) else { return }
        
        let fileURL = cacheDirectory.appendingPathComponent(key)
        
        do {
            try data.write(to: fileURL)
        } catch {
            print("❌ Ошибка сохранения изображения на диск: \(error)")
        }
    }
    
    private func loadImageFromDisk(forKey key: String) -> UIImage? {
        let fileURL = cacheDirectory.appendingPathComponent(key)
        
        guard let data = try? Data(contentsOf: fileURL),
              let image = UIImage(data: data) else {
            return nil
        }
        
        return image
    }
    
    private func getDiskCacheSize() -> Int {
        do {
            let contents = try fileManager.contentsOfDirectory(at: cacheDirectory, includingPropertiesForKeys: [.fileSizeKey])
            return try contents.reduce(0) { sum, url in
                let resourceValues = try url.resourceValues(forKeys: [.fileSizeKey])
                return sum + (resourceValues.fileSize ?? 0)
            }
        } catch {
            return 0
        }
    }
    
    private func cleanupOldFiles() {
        do {
            let contents = try fileManager.contentsOfDirectory(at: cacheDirectory, includingPropertiesForKeys: [.creationDateKey, .fileSizeKey])
            
            // Сортируем по дате создания (старые сначала)
            let sortedFiles = try contents.sorted { file1, file2 in
                let date1 = try file1.resourceValues(forKeys: [.creationDateKey]).creationDate ?? Date.distantPast
                let date2 = try file2.resourceValues(forKeys: [.creationDateKey]).creationDate ?? Date.distantPast
                return date1 < date2
            }
            
            // Удаляем старые файлы, если размер кэша превышает лимит
            var currentSize = getDiskCacheSize()
            let maxSize = maxDiskSize
            
            for fileURL in sortedFiles {
                if currentSize <= maxSize { break }
                
                let fileSize = try fileURL.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
                try fileManager.removeItem(at: fileURL)
                currentSize -= fileSize
            }
        } catch {
            print("❌ Ошибка очистки старых файлов: \(error)")
        }
    }
    
    @objc private func handleMemoryWarning() {
        // При нехватке памяти очищаем кэш
        cache.removeAllObjects()
        print("🧹 Кэш изображений очищен из-за нехватки памяти")
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
    }
}

// MARK: - AsyncImage Cache Extension
extension ImageCache {
    func getImageAsync(forKey key: String) async -> UIImage? {
        return await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async { [weak self] in
                guard let image = self?.getImage(forKey: key) else {
                    continuation.resume(returning: nil)
                    return
                }
                continuation.resume(returning: image)
            }
        }
    }
    
    func setImageAsync(_ image: UIImage, forKey key: String) async {
        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            DispatchQueue.global(qos: .userInitiated).async { [weak self] in
                self?.setImage(image, forKey: key)
                continuation.resume()
            }
        }
    }
}

// MARK: - UIImage Extension for Caching
extension UIImage {
    func cacheImage(forKey key: String) {
        ImageCache.shared.setImage(self, forKey: key)
    }
    
    static func cachedImage(forKey key: String) -> UIImage? {
        return ImageCache.shared.getImage(forKey: key)
    }
}

// MARK: - String Extension for Image Keys
extension String {
    var imageCacheKey: String {
        // Создаем безопасный ключ для кэша
        return self.replacingOccurrences(of: " ", with: "_")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "\\", with: "_")
            .replacingOccurrences(of: ":", with: "_")
            .replacingOccurrences(of: "*", with: "_")
            .replacingOccurrences(of: "?", with: "_")
            .replacingOccurrences(of: "\"", with: "_")
            .replacingOccurrences(of: "<", with: "_")
            .replacingOccurrences(of: ">", with: "_")
            .replacingOccurrences(of: "|", with: "_")
    }
}
