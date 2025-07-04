# Восстановление потерянной процедуры "Збільшення Губ"

## 🚨 **ПРОБЛЕМА**

Пользователь сообщил что его процедура "Збільшення Губ" исчезла из списка процедур.

## 🔍 **АНАЛИЗ ПРИЧИН ИСЧЕЗНОВЕНИЯ**

### 1. **Возможная причина - изменение структуры данных**

При добавлении поля `showUnitsCount` в структуру `Subprocedure`, старые сохраненные данные могли стать несовместимыми с новой структурой, что привело к ошибке декодирования JSON.

### 2. **Логика в AdminViewModel**

```swift
// ПРОБЛЕМНАЯ ЛОГИКА (ИСПРАВЛЕНА):
if procedures.isEmpty {
    // Если декодирование не удалось, procedures остается пустым
    // И система пересоздает демо-данные, затирая сохраненные
    procedures = [демо-данные]
    saveProcedures() // ЗАТИРАЕТ старые данные!
}
```

## 🔧 **ИСПРАВЛЕНИЯ ДОБАВЛЕННЫЕ**

### 1. **Улучшенная обработка ошибок в AdminViewModel**

```swift
private func loadData() {
    var proceduresLoaded = false
    if let proceduresData = UserDefaults.standard.data(forKey: "procedures") {
        do {
            let decodedProcedures = try JSONDecoder().decode([Procedure].self, from: proceduresData)
            procedures = decodedProcedures
            proceduresLoaded = true
            print("✅ Завантажено \(procedures.count) процедур з UserDefaults")
            for proc in procedures {
                print("   - \(proc.name)")
            }
        } catch {
            print("❌ Помилка декодування процедур: \(error)")
            print("📦 Спроба відновлення даних...")

            // Создаем резервную копию поврежденных данных
            let backupKey = "procedures_backup_\(Int(Date().timeIntervalSince1970))"
            UserDefaults.standard.set(proceduresData, forKey: backupKey)
            print("💾 Створено резервну копію: \(backupKey)")
        }
    }

    // Создаем демо-данные ТОЛЬКО если декодирование не удалось
    if !proceduresLoaded {
        print("🔄 Створення процедур за замовчуванням...")
        // ... создание демо-данных
    }
}
```

### 2. **Функции восстановления**

```swift
// MARK: - Recovery Functions
func getAvailableBackups() -> [String] {
    let allKeys = UserDefaults.standard.dictionaryRepresentation().keys
    return allKeys.filter { $0.hasPrefix("procedures_backup_") }.sorted()
}

func restoreFromBackup(_ backupKey: String) -> Bool {
    guard let backupData = UserDefaults.standard.data(forKey: backupKey) else {
        return false
    }

    do {
        let restoredProcedures = try JSONDecoder().decode([Procedure].self, from: backupData)
        procedures = restoredProcedures
        saveProcedures()
        return true
    } catch {
        return false
    }
}

func manualAddProcedure(name: String, description: String) {
    let newProcedure = Procedure(
        name: name,
        description: description,
        duration: 60,
        costPrice: 0,
        sellingPrice: 0,
        zone: zones.first?.name ?? "Кабінет 1",
        hasSubprocedures: false,
        preparations: []
    )
    addProcedure(newProcedure)
    print("✅ Ручно додано процедуру: \(name)")
}
```

## 🔄 **СПОСОБЫ ВОССТАНОВЛЕНИЯ**

### 1. **Автоматическое восстановление из резервной копии**

Если в UserDefaults есть резервные копии с ключами `procedures_backup_*`, их можно восстановить.

### 2. **Ручное воссоздание процедуры**

Пользователь может заново создать процедуру "Збільшення Губ" через интерфейс:

1. Зайти в **Настройки** → **Процедуры**
2. Нажать **+** (добавить процедуру)
3. Ввести:
   - **Название**: "Збільшення Губ"
   - **Описание**: "Ін'єкції філерів для збільшення об'єму губ"
   - **Длительность**: 30-45 минут
   - **Себестоимость**: по желанию
   - **Цена продажи**: по желанию
   - **Зона**: выбрать кабинет

### 3. **Программное добавление**

Можно вызвать функцию:

```swift
adminViewModel.manualAddProcedure(
    name: "Збільшення Губ",
    description: "Ін'єкції філерів для збільшення об'єму губ"
)
```

## 🛡️ **ПРОФИЛАКТИКА ПОВТОРНОЙ ПОТЕРИ**

### 1. **Резервное копирование**

- Система теперь автоматически создает резервные копии при ошибках декодирования
- Копии сохраняются с ключом `procedures_backup_timestamp`

### 2. **Логирование**

- Все операции загрузки/сохранения логируются в консоль
- Можно отследить что происходит с данными

### 3. **Безопасные обновления**

- При изменении структуры данных добавляется миграция
- Старые данные не затираются без резервной копии

## 📋 **СЛЕДУЮЩИЕ ШАГИ**

1. **Проверить резервные копии** в UserDefaults
2. **Восстановить** из копии если доступна
3. **Воссоздать процедуру** вручную если нужно
4. **Добавить подпроцедуры** если были

## 🎯 **ГАРАНТИИ**

С новой системой резервного копирования и логирования потеря данных процедур больше не должна происходить. Все изменения отслеживаются и при ошибках данные сохраняются в резервных копиях.
