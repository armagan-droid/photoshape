# Spec 08 — Ayırt edici akış: paylaşımdan giriş, benzerlik halkası, örnek ve seninki

> `/speckit.specify` girdisi. Sürüm: **v1 (MVP)**. Bağımlılık: 01, 04, 05, 06, 07a.
>
> **2026-11-27:** Kullanıcı davranışı araştırması ve tasarım taslağından çıktı (tasarım tuvali: "Photoshape — araştırmaya dayalı arayüz tasarımı"). Bulgular:
> - İlham ekran görüntüsü ve kayıt olarak birikiyor; kullanıcının yolu uzun (gör → ekran görüntüsü → uygulamayı aç → galeriden seç).
> - "Yeniden çektim" paylaşımları ayrı bir içerik türü; insanlar örneğe ne kadar yaklaştıklarını görmek istiyor.
> - Rakiplerde övülen tek şey taslağın kadrajı oturtmaya yardım etmesi; uygulamanın kendine ait görsel kimliği yok.
>
> **2026-12-26, 70'ler şeridi:** Görsel kimlik (Hikâye 5) retro bir görünüme geçti. Üç yön çizildi (metal gövde, 90'lar kompakt, 70'ler şeridi); geliştirici 70'ler şeridini seçti. Tek vurgu rengi, New York başlıklar ve "yazı karakteri dosyası eklenmez" kararı değişti. Düğmelerin işlevi, işaretlerin anlamı ve kaydedilen fotoğraf değişmedi.
>
> **2026-12-21:** Hazır örnekler gerçek fotoğraflarla değiştirildi (geliştiricinin isteği: "Örnek fotoğraflar eklemek gerekli… telifsiz fotoğraflar ekle"). Çizimler kafe sahnesi yer tutucularıydı ve spec 11'in okumalarını (konunun adı, ışık türü, kişi) göstermiyordu. Hikâye 2 ve FR-005 buna göre güncellendi.
>
> **2026-12-04:** Fotoğrafı arkadaşın çektiği mod (tuvalde 2 ve 4) geliştiricinin kararıyla kaldırıldı; kapsam dışıdır. Constitution değişikliği önerisi geri çekildi.

## Kullanıcı senaryoları

### Hikâye 1 — Paylaş menüsünden örnek (P1)

Kullanıcı ekran görüntüsü aldığında köşedeki küçük resimden, Fotoğraflar'dan ya da bir resmi paylaşabilen herhangi bir uygulamadan "Paylaş → Photoshape" ile örnek gönderir.

**Kabul senaryoları**
1. **Verilen:** kullanıcı bir resmi Paylaş menüsünden Photoshape'e gönderdi. **O zaman:** küçük bir pencere örneği gösterir ve "Photoshape'te aç" der. Dokununca uygulama açılır, örnek okunur ve kart açılır (spec 05 Hikâye 7.1). Örnek, galeriden seçilmiş gibi Örneklerim'e eklenir.
2. **Verilen:** paylaşılan şey bir resim değil, bir bağlantı (ör. Instagram'ın "bağlantıyı paylaş" seçeneği). **O zaman:** pencere "Bu bir bağlantı. Gönderinin ekran görüntüsünü alıp onu paylaş." der. Uygulama bağlantıyı açmaz ve oradan resim indirmez (Constitution I: izin verilen ağ trafiği dışında istek yoktur).
3. **Verilen:** ödeme açık ve haftalık kota dolu (spec 07 Hikâye 2). **O zaman:** uygulama açıldığında galeriden seçmedeki gibi ödeme ekranı açılır; örnek eklenmez.
4. Uygulama yalnızca paylaşılan resmi okur; Fotoğraflar kütüphanesine erişim istemez.

### Hikâye 2 — Hazır örneklerle dene (P2)

**Kabul senaryoları**
1. **Verilen:** ilk açılış, hiç örnek yok. **O zaman:** açılış ekranı galeriden seçmenin yanında uygulamayla gelen 12 gerçek fotoğrafı yana kayan bir sırada gösterir ("Bunlarla dene"): latte, pencere önü kahvaltı, tepeden masa, gün batımında sahilde yürüyen kişi, ağaçlı sokak, pencere önünde kedi, üç köpek; 2026-12-23'te eklenen kişili sahneler: yolda yürüyen kişi (boydan), yan yana iki kişi, altın saat, gün batımı silueti, pencere önünde şapkalı siluet. Birine dokunmak onu örnek olarak ekler ve kartı açar. (2026-12-21'e kadar 3 çizim vardı.)
2. Hazır örnekler kotaya sayılmaz (spec 07 Hikâye 2).
3. Açılış ekranı paylaş menüsünden örnek gönderilebileceğini tek cümleyle söyler.
4. **Verilen:** kamera açık, örnekli ya da örneksiz (2026-12-22). **Olduğunda:** kamera ekranının sağ üst köşesindeki ev simgesine dokunulur. **O zaman:** açılış ekranı yeniden gelir. Seçili örnek silinmez: alttaki düğme "Kameraya dön" olur ve aynı örnekle kameraya döner (örnek yoksa "Örneksiz çek"). Ev simgesi yalnızca gezinme öğesidir (Constitution II, açık grup).
5. Daha önce eklenmiş bir hazır örneğe yeniden dokunmak onu seçer ve kartını açar; Örneklerim'e kopya eklenmez.

### Hikâye 3 — Benzerlik halkası (P1)

Deklanşörün çevresindeki halka, kare örneğe yaklaştıkça dolar.

**Kabul senaryoları**
1. **Verilen:** örnek seçili ve örnekte konu var. **O zaman:** halka 0–100 arasında bir benzerlik gösterir; altında "%72 benziyor" yazar. Örnekte konu yoksa ya da sahnede konu bulunamıyorsa halka boştur ve yazı görünmez.
2. Benzerlik, yönlendirmenin kullandığı ölçümlerden gelir: telefonun açısı, konunun boyu ve yeri, kişide poz, ışığın geldiği taraf. Renk sayılmaz, çünkü uygulama rengi kendisi eşler.
3. "Hazır" olduğunda (spec 04 Hikâye 5.3) benzerlik en az %85'tir; hazır değilken bir yönlendirme gösteriliyorsa %85'in altındadır.
4. Halka sakin değişir: değer bir saniyede en fazla birkaç kez güncellenir ve yumuşak geçer; titremez.
5. Halka bilgidir: çekimi değiştirmez, otomatik çekim yapmaz (Constitution II). Örnek yokken deklanşör bugünkü gibidir.

### Hikâye 4 — Örnek ve seninki (P1)

**Kabul senaryoları**
1. **Verilen:** örnekle çekilmiş bir fotoğraf. **O zaman:** inceleme ekranında örnek ile çekilen kare yan yana görünür; altında çekim anındaki benzerlik ("%91 benziyor") ve en fazla 3 kısa not: tutan parçalar ("Açı tuttu", "Kadraj tuttu", "Poz tuttu", "Işık tuttu") ve en çok ayrılan tek parça ("Biraz daha yaklaşabilirdin" gibi).
2. Örneksiz çekimde inceleme ekranı bugünkü gibidir.
3. Paylaşılan ve kaydedilen görselde yalnızca kullanıcının karesi vardır. Örnek başkasının fotoğrafı olabilir; uygulama onu hiçbir yere göndermez.

### Hikâye 5 — Görsel kimlik (P2)

Görünüm (2026-12-26): **70'ler şeridi**. Renkler ve ortak parçalar `UI/Theme.swift` dosyasındadır.

1. **Dört şerit** (dıştan içe kırmızı, turuncu, sarı, yeşil) uygulamanın işaretidir: açılış ekranının köşesinde kavis, kamera ekranında deklanşörün arkasından geçen bant. Deklanşörün çevresindeki üç halka ilk üç şerittir ve benzerlikle birlikte dolar (Hikâye 3); şerit orada süs değil bilgidir.
2. **Okunan ekranlar krem kâğıttır** (açılış, kart, Örneklerim, ödeme, diğer kareler, paylaşım penceresi). **Fotoğrafa bakılan ekranlar koyudur** (kamera, sonuç): açık zemin, çekerken görüntünün parlaklığını ve rengini yanlış algılatır.
3. Örnekler ve çekilen kareler beyaz kenarlı baskı gibi gösterilir. Sonuç ekranında iki fotoğraf ince kenarlıdır ki boyları aynı kalsın.
4. Vurgu rengi koyu zeminde sarı şerit (#F7BD45), krem zeminde koyu kırmızıdır (#A8321A). Eski örneklerin kayıtlı taslakları önceki kehribarla kalır; yenileri sarı şeritle çizilir.
5. Büyük başlıklar Fraunces Black ile yazılır (SIL OFL 1.1; `Fonts/Fraunces-Black.ttf`, 48 KB, yalnızca Latin harfleri, lisans metni yanında ve uygulamanın içinde). Diğer yazılar sistemin yuvarlak yazısıdır. Paylaşım penceresinde dosya yoktur, başlığı sistemin serif yazısıdır.
6. Lens düğmeleri ve ev simgesi önizlemenin dışındadır; görüntünün üstünde yalnızca örneğin küçük resmi, taslak, işaret ve gerektiğinde cümle durur.
7. Dinamik yazı boyutuna ve kontrast kurallarına uyulur (yazı, bulunduğu zeminde en az 4.5:1). Açılış ekranı büyük yazıda kayar, düğmeleri altta sabit kalır; sabit boyutlu yuvarlak düğmelerin içi belli bir boyuttan sonra büyümez.

## Fonksiyonel gereksinimler

- **FR-001:** Paylaş uzantısı ayrı bir hedeftir; yalnızca resim kabul eder (`public.image`). Resmi uygulamayla paylaşılan bir App Group klasörüne yazar ve uygulamayı `photoshape://` bağlantısıyla açar. Uygulama açıldığında bekleyen resmi alır, siler ve galeriden seçilmiş gibi işler.
- **FR-002:** Uzantı ağa çıkmaz, resmi analiz etmez, kendi başına bir şey saklamaz (yalnızca uygulama alana kadar bekleyen tek resim).
- **FR-003:** Benzerlik bir beyin modülüdür (CompositionKit `MatchScore`): girdi yönlendirmenin girdileri, çıktı 0…1 genel değer ve parça değerleri. macOS'ta test edilir. Her parça kendi yönlendirme eşiğine göre ölçülür; eşikte 0.85 verir.
- **FR-004:** Çekim anındaki benzerlik ve parça değerleri fotoğrafla birlikte yalnızca bellekte tutulur (inceleme ekranı için); dosyaya yazılmaz.
- **FR-005:** Hazır örnekler `LookKit` paketindeki `Resources/Examples` klasöründeki gerçek fotoğraflardır (`ExampleCatalog`); kota sayacına eklenmez. Sıra ve lisans kayıtları `examples.json` dosyasındadır.
  - **Lisans:** Yalnızca CC0 (kamu malı) fotoğraflar, StockSnap'ten (fotoğrafçılar doğrudan CC0 ile yükler; atıf gerekmez, kayıtta yine de yazılır). Rawpixel'in "public domain" etiketleri başka sitelerden alınmış fotoğraflara da konduğu için kullanılmaz. Lisans kontrolü (`LicenseCheck.exampleProblems`, spec 03 FR-009) her görselin kaydı olmasını ister; bu klasörde yer tutucu hiçbir derlemede kabul edilmez.
  - **Kişiler:** CC0 yalnızca telif hakkını kapsar, kişilik hakkını kapsamaz. Bu yüzden yüzü tanınan kişi içeren fotoğraf alınmaz (yalnızca arkadan, uzaktan). Okunabilir marka da alınmaz.
  - **Kamera bilgisi:** Bu fotoğraflarda EXIF yoktur; kartta lens ve uzaklık yazmaz. Ekran görüntüsü kırpması (spec 05 FR-003) bu fotoğraflara uygulanmaz.
  - Boyut: uzun kenar 960 px (kaynağın verdiği), JPEG %80; toplam ≈ 2,3 MB.

## Başarı kriterleri

- **SC-001:** Ekran görüntüsünden karta: köşedeki resme dokun → Paylaş → Photoshape → "Photoshape'te aç": 4 dokunuş, uygulamanın açılıp kartı göstermesi ≤ 3 sn (iPhone 17).
- **SC-002:** Sentetik sahnelerde: yönlendirme yokken (hazır) benzerlik ≥ 0.85; herhangi bir yönlendirme varken < 0.85; konu yokken 0.
- **SC-003:** Benzerlik, örneğe yaklaştıkça artar: sentetik bir dizide (konu örneğin yerine adım adım yaklaşırken) her adım bir öncekinden küçük değildir.
- **SC-004:** UI testleri: hazır örnekle başlama, inceleme ekranında yan yana görünüm ve notlar, örneksiz çekimde yan yana görünüm olmaması.

## Elle test listesi

- [ ] iPhone 17: ekran görüntüsünden ve Fotoğraflar'dan paylaşım; Instagram bağlantısı paylaşınca açıklama cümlesi
- [ ] Benzerlik halkası gerçek sahnede titriyor mu, "hazır" ile tutarlı mı
- [ ] Yan yana görünüm dikey ve yatay örnekte doğru oranda mı
- [ ] "Bunlarla dene" sırası yana kayıyor mu; 12 fotoğrafın her biri kartı açıyor mu
