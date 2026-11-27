# Spec 08 — Ayırt edici akış: paylaşımdan giriş, benzerlik halkası, örnek ve seninki

> `/speckit.specify` girdisi. Sürüm: **v1 (MVP)**. Bağımlılık: 01, 04, 05, 06, 07a.
>
> **2026-11-27:** Kullanıcı davranışı araştırması ve tasarım taslağından çıktı (tasarım tuvali: "Photoshape — araştırmaya dayalı arayüz tasarımı"). Bulgular:
> - İlham ekran görüntüsü ve kayıt olarak birikiyor; kullanıcının yolu uzun (gör → ekran görüntüsü → uygulamayı aç → galeriden seç).
> - "Yeniden çektim" paylaşımları ayrı bir içerik türü; insanlar örneğe ne kadar yaklaştıklarını görmek istiyor.
> - Rakiplerde övülen tek şey taslağın kadrajı oturtmaya yardım etmesi; uygulamanın kendine ait görsel kimliği yok.
>
> Fotoğrafı arkadaşın çektiği mod (tuvalde 2 ve 4) kamera ekranının davranışını değiştirdiği için Constitution değişikliği ister; ayrı önerildi (bu spec'in sonunda) ve onaylanana kadar kapsam dışıdır.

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
1. **Verilen:** ilk açılış, hiç örnek yok. **O zaman:** açılış ekranı galeriden seçmenin yanında uygulamayla gelen 3 örneği gösterir ("Bunlarla dene"). Birine dokunmak onu örnek olarak ekler ve kartı açar.
2. Hazır örnekler kotaya sayılmaz (spec 07 Hikâye 2).
3. Açılış ekranı paylaş menüsünden örnek gönderilebileceğini tek cümleyle söyler.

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

1. Tek bir vurgu rengi (sıcak kehribar) Apple Kamera'nın sarısının yerine kullanılır: seçili lens, "Böyle çek" numaraları, benzerlik halkası, taslak çizgisi.
2. Kart ve sonuç ekranındaki büyük başlıklar sistemin serif yazı karakteriyle (New York) yazılır; uygulamaya yazı karakteri dosyası eklenmez.
3. Dinamik yazı boyutuna ve kontrast kurallarına uyulur (vurgu rengi siyah zeminde en az 4.5:1).

## Fonksiyonel gereksinimler

- **FR-001:** Paylaş uzantısı ayrı bir hedeftir; yalnızca resim kabul eder (`public.image`). Resmi uygulamayla paylaşılan bir App Group klasörüne yazar ve uygulamayı `photoshape://` bağlantısıyla açar. Uygulama açıldığında bekleyen resmi alır, siler ve galeriden seçilmiş gibi işler.
- **FR-002:** Uzantı ağa çıkmaz, resmi analiz etmez, kendi başına bir şey saklamaz (yalnızca uygulama alana kadar bekleyen tek resim).
- **FR-003:** Benzerlik bir beyin modülüdür (CompositionKit `MatchScore`): girdi yönlendirmenin girdileri, çıktı 0…1 genel değer ve parça değerleri. macOS'ta test edilir. Her parça kendi yönlendirme eşiğine göre ölçülür; eşikte 0.85 verir.
- **FR-004:** Çekim anındaki benzerlik ve parça değerleri fotoğrafla birlikte yalnızca bellekte tutulur (inceleme ekranı için); dosyaya yazılmaz.
- **FR-005:** Hazır örnekler `LookKit` paketindeki örnek görsellerdir; kota sayacına eklenmez.

## Başarı kriterleri

- **SC-001:** Ekran görüntüsünden karta: köşedeki resme dokun → Paylaş → Photoshape → "Photoshape'te aç": 4 dokunuş, uygulamanın açılıp kartı göstermesi ≤ 3 sn (iPhone 17).
- **SC-002:** Sentetik sahnelerde: yönlendirme yokken (hazır) benzerlik ≥ 0.85; herhangi bir yönlendirme varken < 0.85; konu yokken 0.
- **SC-003:** Benzerlik, örneğe yaklaştıkça artar: sentetik bir dizide (konu örneğin yerine adım adım yaklaşırken) her adım bir öncekinden küçük değildir.
- **SC-004:** UI testleri: hazır örnekle başlama, inceleme ekranında yan yana görünüm ve notlar, örneksiz çekimde yan yana görünüm olmaması.

## Elle test listesi

- [ ] iPhone 17: ekran görüntüsünden ve Fotoğraflar'dan paylaşım; Instagram bağlantısı paylaşınca açıklama cümlesi
- [ ] Benzerlik halkası gerçek sahnede titriyor mu, "hazır" ile tutarlı mı
- [ ] Yan yana görünüm dikey ve yatay örnekte doğru oranda mı

## Constitution değişikliği önerisi (onay bekliyor): "Arkadaşın çeksin" modu

Fotoğrafta olacak kişi örneği seçer ve telefonu arkadaşına verir. Kartta "Kim çekecek? Ben / Arkadaşım" sorusu olur. "Arkadaşım" seçilince kamera ekranı telefonu tutan kişiye göre düzenlenir: örnek üstte büyük, tek ve büyük bir yönlendirme cümlesi, olumlu geri bildirim ("Çok yaklaştın, böyle devam!"), daha büyük deklanşör.

Bu seçim kamera ekranının davranışını değiştirdiği için Constitution II'deki kapalı listeye bir öğe eklemeyi gerektirir:
- "çekecek kişinin seçimi (ben / arkadaşım): yalnızca kamera ekranının yerleşimini ve cümlelerin tonunu değiştirir; çekimi, görünümü ve ayarları değiştirmez."

Sürüm 2.2.0 olur. Onaylanırsa bu spec'e Hikâye 6 olarak eklenir.
