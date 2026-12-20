# Test seti (spec 00)

Gerçek kafe/yemek kareleri ve etiket dosyaları. Uygulama derlemesine girmez. Beyin testleri sete yalnızca `TestSetKit` üzerinden ulaşır.

> **İlk kareyi commit etmeden önce:** `brew install git-lfs && git lfs install`. Görüntüler `.gitattributes` ile LFS'e gider.

## Çekim

- iPhone Kamera uygulaması, HEIC (Ayarlar → Kamera → Biçimler → Yüksek Verimlilik).
- Derinlik verisi için mümkün olduğunca **Portre** modu. `has_depth = true` kotası 10 kare.
- Kötü pozlanmış eşler için aynı sahneyi pozlamayı bilerek kaydırarak (güneş simgesini sürükleyerek) tekrar çek ve aynı `pair_id`'yi ver.
- Çift türleri (2026-12-04): grupta iyi ve kötü pozlanmış kare varsa **pozlama çifti**, iyi ve kötü kompozisyonlu kare varsa **kompozisyon çifti** sayılır; bir grup ikisi birden olabilir. 5 çiftin **en az 3'ü kompozisyon çifti** olmalı: aynı sahneyi bir kez düzgün, bir kez kötü kadrajla (fazla uzak, eğik, kesik konu…) çek ve aynı `pair_id`'yi ver.
- Dosyaları Mac'e AirDrop ile (orijinal biçimde) aktar ve `TestSet/` altına koy. İstersen alt dizinlere böl (`TestSet/cafe_food/…`). `id` tüm sette benzersiz olmalı.

## Etiketleme

```sh
cd Packages/TestSetKit
swift run testset init-labels      # her etiketsiz kareye boş bir IMG_xxxx.json üretir
swift run testset-labeler          # bölgeleri kare üzerinde sürükleyerek işaretle (aşağıda)
swift run testset validate         # hataları, eksik bölgeleri, etiketsiz kareleri, kotaları ve dağılımı gösterir
swift run testset validate --strict  # kotalar dolmadıysa ya da bölge eksikse de 1 ile çıkar (SC-002 kapısı)
swift run testset schema > /tmp/labels.schema.json   # editör tamamlaması için JSON Schema
```

Örnek etiket dosyası (`IMG_0012.json`):

```json
{
  "id": "IMG_0012",
  "category": "cafe_food",
  "scene_type": "drink_closeup",
  "light": ["window_daylight", "backlit"],
  "exposure": "under",
  "white_balance": "neutral",
  "highlights_clipped": true,
  "sharpness": "sharp",
  "composition": "bad",
  "composition_issue": "subject_cut",
  "subject_region": {"x": 0.28, "y": 0.31, "w": 0.46, "h": 0.4},
  "neutral_region": [
    {"x": 0.62, "y": 0.12, "w": 0.1, "h": 0.08}
  ],
  "people_visible": "hands",
  "pair_id": "latte-pencere",
  "notes": "fincan kenarı kesik"
}
```

Kurallar:
- `light` her zaman bir dizidir.
- `composition_issue` yalnızca `composition = "bad"` olduğunda yazılır ve o zaman zorunludur.
- `has_depth`, `device` ve `lens` yazılmaz, dosyadan okunur.
- Bilinmeyen alan hata verir; yazım hatalarını böyle yakalarız.
- İsteğe bağlı (2026-11-23, spec 05 kartı): `camera_angle` (`top_down`, `angled`, `eye_level`), `light_direction` (`left`, `right`, `front`, `back`, `top`, `diffuse`; fotoğrafı çekenin gözünden) ve `light_quality` (`soft`, `hard`). Emin değilsen yazma; boş alan o karenin ilgili ölçüme girmemesi demektir.
- İsteğe bağlı (2026-11-25, spec 06 seri çekim): `burst_id` (aynı serinin kareleri aynı değeri taşır) ve `eyes_closed_count` (gözü kapalı görünen kişi sayısı, 0 ve üstü tam sayı). Serinin her karesine `sharpness` ayrıca yazılır.
- İsteğe bağlı (2026-12-04, spec 04 FR-010): `split` (`train` ya da `test`). Bir modeli eğitmek için ayırdığın karelere `"split": "train"` yaz; bu kareler hiçbir ölçüme ve kotaya girmez. Boş bırakılan kare `test` sayılır. Bugün eğitilen bir model yok; bu alanı ancak sahne sınıflandırıcısı eğitilmesi gerekirse kullan.
- İsteğe bağlı (2026-12-09, spec 10 kişiyi yerleştirme): `people_count` (öndeki kişi sayısı, arka plandakiler hariç; 6'dan fazlası kalabalık sayılır), `people_feet` (her kişinin iki ayağının ortası, `[{"x": 0.4, "y": 0.9}]`; ayak görünmüyorsa boş dizi) ve `camera_height` (`above`, `right`, `below`: telefon kadraja göre doğru yüksekliğin üstünde mi, doğru mu, altında mı; yakın çekimde göz, belden yukarıda göğüs, tam boyda kalça hizası doğrudur). **Yüzü görünen kişili kareler depoya girmez;** telefonda ve Mac'te yerel kalır.
- İsteğe bağlı (2026-12-20, spec 11 ayrıntılı tarif): `subject_name` (konunun adı, spec 11'in listesinden ya da `other`), `posture` (`standing`, `sitting`, `other`), `gaze` (`camera`, `left`, `right`, `down`, `away`), `shot_height` (kameranın kişiye göre yüksekliği: `knee`, `waist`, `eye`, `above`), `light_type` (`golden`, `window`, `overcast`, `night`, `flash`, `other`), `face_light` (`left`, `right`, `even`) ve `tilted` (`true`/`false`). Kişili kareler için yukarıdaki kural geçerlidir.
- Bölgeler elle yazılmaz, `testset-labeler` ile işaretlenir. Eksik bölge hata değil, "eksik" olarak raporlanır; kare testlerde kullanılmaya devam eder. `--strict` ise eksik bölgede başarısız olur.

## Bölgeleri işaretleme (`testset-labeler`)

Kare başına hedef: 2–3 dakika (bölgeler dahil).

- Kare, Fotoğraflar'da görüldüğü yönelimde açılır. Koordinatlar 0–1 arası, sol üstten başlar.
- **S**: konu modu. Ana konunun (tabak, fincan) çevresine sürükle. Yeni bir sürükleme eskisinin yerine geçer. Birden fazla konu varsa en önemlisini işaretle.
- **N**: nötr modu. Gerçekte beyaz ya da gri olan bir yüzeyin (tabak, fincan, peçete) üzerine sürükle. Birden fazla bölge eklenebilir. **Patlamış (bembeyaz, dokusuz) alanı işaretleme.**
- **⌫**: geçerli moddaki son bölgeyi siler. **← / →**: önceki / sonraki kare.
- Her değişiklik hemen JSON'a kaydedilir. Yalnızca `subject_region` ve `neutral_region` yazılır, diğer alanlara dokunulmaz.
- Listedeki işaretler: yeşil = tamam, turuncu = eksik bölge var, kırmızı = etiket hatası, kesikli = etiket dosyası yok.

Hangi karede zorunlu:
- `subject_region`: `scene_type` `cafe_interior` ya da `other` değilse.
- `neutral_region`: `light` içinde `warm_indoor` ya da `mixed` varsa.

Alanların ve kotaların tamamı için bkz. `specs/00-test-seti.md`.

## Ekran görüntüsü seti (`TestSet/screenshots/`, spec 05 SC-003)

Instagram ya da başka bir uygulamanın ekran görüntüleri, uygulamanın fotoğrafı arayüzden ne kadar doğru ayırdığını ölçmek için. **Yalnızca kendi hesabının ya da izin aldığın hesapların gönderileri** (spec 05 açık soru 1). Repo herkese açık: commit etmeden önce görünürlüğü yeniden kontrol et.

- Hedef: en az 20 görüntü; açık ve koyu tema, tekli ve atlıkarınca gönderi.
- Her görüntünün yanında aynı adlı bir JSON:

```json
{
  "id": "IMG_0201",
  "app": "instagram",
  "theme": "dark",
  "carousel": false,
  "photo_region": {"x": 0, "y": 0.21, "w": 1, "h": 0.46}
}
```

- `app`: `instagram`, `pinterest`, `other` · `theme`: `light`, `dark` · `carousel`: `true` / `false` · `notes` isteğe bağlı.
- `photo_region`'ı `testset-labeler` ile işaretle: bu dizindeki görüntülerde araç kendiliğinden **Photo** moduna geçer; gönderideki fotoğrafın çevresine sürükle (profil satırı, düğmeler ve atlıkarınca noktaları dışarıda kalsın).
- `testset validate` bu dizini ayrıca doğrular ve sayısını raporlar; buradaki görüntüler kare sayılmaz.

## Testlerde kullanım

```swift
import TestSetKit

let set = try TestSet.locate()   // $PHOTOSHAPE_TESTSET ya da depo kökündeki TestSet/
let dimWarm = set.frames { $0.labels.light.isSuperset(of: [.dim, .warmIndoor]) }
let image = try dimWarm[0].loadImage()   // Fotoğraflar'daki yönelimde; bölgeler bu uzaydadır
let depth = try dimWarm[0].loadDepth()   // aynı yönelimde; derinlik yoksa nil
let subject = dimWarm[0].labels.subjectRegion?.pixelRect(width: image.width, height: image.height)
// set.frames eğitim karelerini içermez (split = train); onlar yalnızca set.trainingFrames ile istenir.
let shots = try ScreenshotSet.load(testSetRoot: set.root).screenshots
```
