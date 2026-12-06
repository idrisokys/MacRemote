# Mac Remote

Bluetooth kumandanın (ör. eski Xiaomi Mi TV Stick kumandası) tuşlarını Mac'te algılayıp istediğin **tuşa veya tuş kombinasyonuna** (ör. `⌘V`) çeviren küçük, tek dosyalık macOS uygulaması.

## Özellikler
- Kumandada bastığın tuşu otomatik algılar
- Yerine tek tuş veya kombinasyon (⌘ ⌥ ⌃ ⇧ + tuş) atayabilirsin
- Atamalar kalıcıdır ve listeden silinebilir
- Harici bağımlılık yok, sadece Swift ve AppKit
- Apple Silicon ve Intel Mac'lerde çalışır (evrensel derleme)

## GitHub'da derleme (kurulum gerektirmez)
Repo her `main` push'unda GitHub Actions ile otomatik derlenir.

1. Repo sayfasında **Actions** sekmesine gir, son çalışmayı aç.
2. Sayfanın altındaki **Artifacts** bölümünden `MacRemote-macos` dosyasını indir ve zip'ten çıkar.

Kalıcı bir sürüm yayınlamak için etiket at, `.app` dosyası **Releases** sayfasına otomatik eklenir:
```bash
git tag v1.0
git push origin v1.0
```
Elle başlatmak için: Actions → Build → **Run workflow**.

## İlk açılış (Gatekeeper)
Uygulama Apple geliştirici hesabıyla imzalanmadığı için macOS ilk açılışta engelleyebilir. Şunlardan birini yap:
- Uygulamaya sağ tık → **Aç** → **Aç**, veya
- Terminal'de: `xattr -dr com.apple.quarantine "Mac Remote.app"`

Sonra **Sistem Ayarları → Gizlilik ve Güvenlik** altında **Erişilebilirlik** ve **Giriş İzleme** bölümlerinde *Mac Remote*'ı etkinleştirip uygulamayı yeniden başlat.

## Yerelde derleme
Xcode Command Line Tools gerekir (`xcode-select --install`).
```bash
./build.sh
open "build/Mac Remote.app"
```

## Kullanım
Uygulama **ikon modunda** çalışır: Dock'ta görünmez, yalnızca menü çubuğunda bir kumanda ikonu olur. İkona tıklayınca pencere doğrudan açılır, pencerenin dışına (başka bir pencereye/uygulamaya) tıklayınca kaybolur, ikona tekrar tıklayınca yeniden açılır. Uygulamayı kapatmak için pencerenin sağ üstündeki **Çıkış** düğmesini kullan. Pencere 350×700 boyutundadır.

1. Kumandayı Mac'e Bluetooth ile eşleştir.
2. Pencerede **Atamayı başlat**'a bas. Atama sırasında ikonun yanında ● görünür.
3. Kumandada bir tuşa bas, pencerede o tuşun satırı belirir. Satırda yalnızca tuş kodu (sayfa:kullanım, ör. `0C:CD`) görünür.
4. Kodun yanındaki **3 kutudan ilkine** tıkla ve klavyeden bir tuş bas. Tek kutu doluysa kumanda tuşu o tuş gibi çalışır.
5. **2. ve 3. kutuyu** da doldurursan tuşlar sırayla basılır (⌘ ⇧ ⌥ ⌃ fn basılı kalır). Örnek: `⌘`, `⇧`, `4` → **Ekran görüntüsü (alan)**; `⌘`, `V` → **Yapıştır**. Boş kutular atlanır.
6. İşin bitince **Atamayı bitir**'e bas. Boş kartlar silinir ve bundan sonra yalnızca atanan tuşlar çalışır.

Atama modundayken kumandadaki tuşlar atamalarını çalıştırmaz, böylece kutuları doldururken yanlışlıkla işlem tetiklenmez.

## Gamepad ile uygulamayı aç/kapat
Pencerede **Aç/kapat kombinasyonu** düğmesine tıkla, gamepad'de istediğin tuşlara (ör. Menü + Görünüm) **birlikte bas**, hepsini bırak; kombinasyon kaydedilir. **Arka planda dinle** kutusunu işaretlersen küçük bir dinleyici oturum açılışında başlar (LaunchAgent) ve uygulama kapalıyken de kombinasyonu bekler: uygulama kapalıysa **açar**, açıksa **kapatır**. Kutu işaretli değilse kombinasyon yalnızca açık uygulamayı kapatır. Uygulamayı taşırsan bir kez açman yeterli, dinleyici yeni yolu kendisi günceller. Dinleyici de **Giriş İzleme** izni ister (uygulamayla aynı izin).

## Profiller (3 profil, tek basışla geçiş)
**Atamayı başlat** düğmesinin sağındaki **Profil tuşu** düğmesine tıklayıp kumandada bir tuşa basarak profil tuşunu seç (yanındaki ✕ ile kaldırılır). O tuşa **her basışta** sıradaki profile geçilir: Profil 1 → Profil 2 → Profil 3 → Profil 1. Geçişte kısa bir "pop" sesi çalar; aktif profil pencerede "Aktif profil" satırında yazar.

- **Profil 1 / Profil 2 / Profil 3** seçiciyle düzenlediğin profili değiştirirsin. **Atamayı başlat** modunda kumandada bastığın tuşlar seçili profile eklenir.
- Profil tuşu yalnızca profil değiştirir, ona ayrıca eylem atanmaz.

## Fare modu
Her satırdaki **⋯** menüsünden klavye tuşu yerine bir **fare eylemi** seçebilirsin:
sol tık, sağ tık, orta tık, çift tık, tekerlek yukarı/aşağı ve imleci yukarı/aşağı/sola/sağa hareket ettirme.

**Kaydırma (TikTok / Instagram Reels vb.):** menüden **📱 Aşağı kaydır**, **📱 Yukarı kaydır**, **📱 Sağa kaydır** veya **📱 Sola kaydır** seçersen tuşa her basışta tek vuruşluk bir kaydırma (tekerlek olayı) yapılır. Mesafeyi **Yukarı/aşağı kaydırma** ve **Sağa/sola kaydırma** çubuklarıyla ayrı ayrı ayarlarsın (varsayılan 120; 1–1000 arası). Yön ters çıkarsa iki seçeneğin atamalarını yer değiştir.

**✍️ Hareket çiz (kendi hareketin):** menüden **✍️ Hareket çiz**'i seçince touchpad benzeri bir kutu açılır. Fareyi basılı tutup hareketi çiz (ör. aşağıdan yukarı çizgi), **Kaydet**'e bas. Kumanda tuşuna basınca bu hareket, imlecin o anki konumundan başlayarak fareyle sürükleme olarak yeniden oynatılır ve imleç yerine döner. Tekerlek kaydırmasına tepki vermeyen uygulamalarda (iPhone Yansıtma, emülatör vb.) bunu kullan. Çizimi değiştirmek için satırdaki hareket düğmesine tıkla.

**Uygulama kısayolu:** menüden **🚀 Uygulama aç**'ı seçip bir `.app` dosyası seç. O kumanda tuşu uygulamayı açar (zaten açıksa öne getirir). Uygulamayı değiştirmek için satırdaki uygulama düğmesine tıkla.

- **İmleç hızı** ve **Tekerlek hızı** çubuklarıyla hızı ayarlarsın (imleç için piksel/kare değeridir).
- Hareket ve tekerlek tuşu basılı tutulduğu sürece devam eder ve ilk 0,7 saniyede yavaştan hızlıya kademeli hızlanır, böylece küçük hareketler de yapabilirsin.
- Tekerlek yönü ters çalışıyorsa (macOS'un "Doğal kaydırma" ayarı yüzünden) yukarı/aşağı atamalarını yer değiştir.
- Kumanda tuşu bırakma sinyali göndermezse hareket en geç 3 saniye sonra durur.

## Nasıl çalışıyor
Kumandalar çoğu zaman tuşları klavye olarak değil HID medya/tüketici sinyali olarak gönderir. Bu uygulama IOKit HID ile doğrudan cihazı dinler, bu yüzden Mac klavyesi etkilenmez (Apple cihazları yok sayılır). Atanan tuşlar `CGEvent` ile sisteme gönderilir.

## Bilinen sınırlamalar
- Kumanda tuşunun orijinal işlevi engellenmez (ör. ses tuşu hem sesi değiştirir hem atamanı çalıştırır). Menü/ok/OK tuşlarında genelde sorun olmaz.
- Tuş basılı tutulunca tekrarlamaz, her basış tek vuruştur.
- Atamalar yalnızca uygulama çalışırken (menü çubuğunda göründüğü sürece) geçerlidir. Çıkış yapınca atamalar çalışmaz.
- Harici (Apple dışı) Bluetooth klavyeler de satır olarak görünür.

## Dil / Language
Sistem dili Türkçe ise arayüz Türkçe, diğer tüm dillerde İngilizce açılır. / The UI is Turkish when the system language is Turkish, English for every other language.

**English quick guide:** click the menu-bar icon to open the window (it hides when you click elsewhere; click the icon again to reopen). Press *Start assigning*, press a key on the remote to add a row (only its code is shown), then fill up to 3 boxes next to it with the keyboard keys to send (e.g. `⌘`,`V`). The **⋯** menu on each row picks mouse, swipe, gesture or app actions. Use *Quit* at the top right to exit.

## Lisans
MIT, ayrıntılar için `LICENSE` dosyasına bak.

## İkon
`icon/make_icon.py` ile (Pillow + numpy) `icon/icon_1024.png` yeniden üretilebilir. `build.sh` bu dosyadan `AppIcon.icns` oluşturur.
