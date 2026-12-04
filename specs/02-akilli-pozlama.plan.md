# Plan notu — Spec 02: tek kare üzerinde düzeltme (SC-001, SC-002)

> 2026-12-04, docs/spec-inceleme.md madde 5. Spec 02 FR-013'ün ölçüm ayrıntısı. Kod değişikliği bu notla yapılmadı.

## Ölçülen değer

- Düzeltme fonksiyonu: `CompositionKit.ExposureDecider.correction(grid:subject:exampleOffset:)` (2026-12-04). Canlı karar `decide(...)` her turda bu düzeltmenin bir kısmını (`gain`) uygular; ikisi aynı fonksiyondan gelir (FR-005).
- Tek kare için düzeltme: kareden `LuminanceGrid` kurulur, konu bölgesi varsa `subject_region` etiketi (spec 00) verilir, yoksa karenin ortası ölçülür. `exampleOffset = 0`.
- Düzeltme = `Correction.stops` (EV, sönümsüz). Pozitif = aydınlat, negatif = karart.
- Kare kameranın kendi pozlamasıyla çekildiği için `bias` "bu kare ne kadar aydınlatılmalı ya da karartılmalı" sorusunun cevabıdır. Canlı görüntüde aynı fonksiyon kare kare çalışır (FR-005).

## "Değişiklik gerekmez" bandı

- Başlangıç: |düzeltme| < 0,3 EV (`ExposureDecider.noChangeBand`). Gerekçe: spec 05 SC-015 aynı sınırı "belirgin parlaklık farkı" için kullanıyor; iki spec aynı ölçeği konuşur.
- Ayar: test setindeki `exposure = good` karelerin düzeltme dağılımına bakılır. Band, SC-002 sağlanırken SC-001'in ≥ %90'ını bozmayan en dar değere çekilir. Ayarlanan değer bu nota yazılır.
- Constitution Geliştirme Akışı 5: band ayarlandıktan sonra yalnızca daraltılabilir; genişletmek gerekçe ister.

## Uygulama görevleri (02-akilli-pozlama.tasks.md'de)

1. Test seti ölçüm testi: `exposure ∈ {under, over, good}` kareleri için yukarıdaki çağrı, işaret ve band denetimi; sonuç "n karenin k'sı" biçiminde yazılır.
2. Etiketsiz `subject_region` durumunda tüm sahneyle ölçüm.
3. Test seti boşken test atlanır (bugünkü test seti ölçüm testleri gibi), başarısız sayılmaz.
