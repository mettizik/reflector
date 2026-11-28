# Емоції — Flutter-застосунок для Android

Український трекер емоцій: випадкові нагадування протягом дня, «океан слів» з 150 емоціями,
короткий контекст (що відбувалося, хто поруч, де), нотатка, історія. Усе зберігається лише на пристрої.

## Що реалізовано

- Потік запису: квадрант «приємність × енергія» → океан слів (рух, щипок-зум, мінікарта, кнопка «усе»)
  → картка з поясненням → контекст у кілька кроків (кожен можна пропустити) → час → збереження.
- Пара емоцій («＋ ще одна емоція»).
- Форма обраної емоції залежить від квадранта: зірка, квітка, чотирилисник, галька.
- Історія на головному екрані, перегляд і видалення запису.
- Випадкові сповіщення у чотирьох вікнах дня (ранок, обід, вечір, ніч); вікна й час редагуються.
- Екран «Статистика» (кнопка на головному екрані): періоди 7/30/90 днів і «усе»; дві згладжені криві
  (приємність і енергія у %) на часовій осі з точками записів; фільтри за тегами; розподіл станів
  за квадрантами; найчастіші емоції; середнє за частинами доби; середнє за оточенням.
- Світла й темна теми, українська локалізація, шрифти вбудовані (Manrope, Literata; ліцензія OFL).

Не реалізовано: віджет на головному екрані, голос і фото, хмарна синхронізація, експорт.

## Запуск

Потрібен Flutter SDK (stable) і Android SDK.

```bash
unzip emotion_app.zip && cd emotion_app
flutter create . --platforms=android --project-name emotion_app --org dev.example
rm -f test/widget_test.dart          # шаблонний тест не підходить
flutter pub get
```

Далі внесіть дві правки в Android-частину (їх `flutter create` не робить).

### 1. `android/app/src/main/AndroidManifest.xml`

Усередині `<manifest>` (поза `<application>`):

```xml
<uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>
<uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED"/>
```

В `<application ...>` додайте атрибути `android:label="Емоції"` і **`android:allowBackup="false"`**
(інакше Android може копіювати базу з емоціями в хмару Google).
Усередині `<application>` додайте:

```xml
<receiver android:exported="false"
    android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver" />
<receiver android:exported="false"
    android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver">
    <intent-filter>
        <action android:name="android.intent.action.BOOT_COMPLETED"/>
        <action android:name="android.intent.action.MY_PACKAGE_REPLACED"/>
        <action android:name="android.intent.action.QUICKBOOT_POWERON"/>
        <action android:name="com.htc.intent.action.QUICKBOOT_POWERON"/>
    </intent-filter>
</receiver>
```

### 2. `android/app/build.gradle.kts` (десугаринг потрібен для сповіщень)

```kotlin
android {
    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        // sourceCompatibility / targetCompatibility залиште як у шаблоні
    }
}
dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
```

Для Groovy (`build.gradle`): `coreLibraryDesugaringEnabled true` у `compileOptions`
і `coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.1.4'` у `dependencies`.

Потім:

```bash
flutter analyze
flutter test
flutter run            # телефон по USB з увімкненим режимом розробника
flutter build apk --release
```

## База даних і ідентифікатори

Схема (SQLite, версія 2) не залежить від тексту:

| Таблиця | Вміст |
|---|---|
| `entries` | `id`, `ts`, `v`, `e` (значення запису, середнє за емоціями), `note` |
| `entry_emotions` | `entry_id`, `ord`, `emotion_id`, `v`, `e` — значення осей на момент запису |
| `tags` | `id`, `kind` (`act` / `who` / `where`), `label`, `custom` |
| `entry_tags` | `entry_id`, `tag_id` |

- `emotion_id` — стабільний номер слова з `lib/data/emotions.dart`. **Його не можна змінювати, перенумеровувати
  чи використовувати повторно**; нове слово отримує наступний вільний номер. Слова можна перейменовувати.
- Типові теги мають фіксовані id (`lib/data/tags.dart`: 1001…, 2001…, 3001…), власні починаються з 10001.
- Значення `v`, `e` зберігаються в кожному записі, тому подальші правки координат слів не змінюють історію й графіки.
- Старі записи з версії 1 (слова як текст) під час першого запуску переносяться автоматично.

## Де що правити

- `lib/data/emotions.dart` — слова, пояснення, координати (v — приємність, e — енергія, від −1 до 1).
  Карта розсувається автоматично, тож координати можна задавати приблизно.
- `lib/services/settings.dart` — типові вікна сповіщень.
- `lib/theme.dart` — кольори й шрифти.

## Про сповіщення

Кожне сповіщення планується як окремий момент (на 7 днів уперед), а розклад перераховується при запуску,
зміні налаштувань і після збереження запису. Використано неточні будильники
(`inexactAllowWhileIdle`), тому Android може зсунути сповіщення на кілька хвилин, а на деяких
прошивках (Xiaomi, Samsung тощо) агресивна економія батареї може їх відкладати.
Якщо так, додайте застосунок у виключення з оптимізації батареї.
Точні будильники потребують окремого дозволу, і для такого застосунку він небажаний.
