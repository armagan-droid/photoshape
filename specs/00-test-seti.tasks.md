# Görevler — Spec 00

- [x] T1 Paket iskeleti, `scripts/test.sh`, `.gitignore`, `.gitattributes`
- [x] T2 Şema testleri (geçerli, eksik, geçersiz değer, bilinmeyen anahtar, koşullu alan, otomatik alan, id uyuşmazlığı) → `LabelSchema` + `FrameLabels`
- [x] T3 Dosya meta verisi testleri (derinlikli/derinliksiz HEIC fikstürü) → `FileMetadata` (ImageIO)
- [x] T4 Yükleyici testleri (etiketsiz kare, sahipsiz etiket, tekrar eden id, sıralama, filtre) → `TestSet`
- [x] T5 Kapsam testleri (dağılım, kotalar, çift kotası) → `CoverageReport`
- [x] T6 CLI: `validate [--strict] [--json]`, `schema`, `init-labels`
- [x] T7 SC-001: 50 karelik sentetik sette doğrulama < 10 sn
- [x] T8 `TestSet/README.md`: çekim ve etiketleme rehberi

## Bölge etiketleri (spec 00 güncellemesi, Constitution v1.1.0)

- [x] T9 Şemaya `subject_region` / `neutral_region` (FR-008): tür, sınır, alan, koşullu beklenti (eksiklik)
- [x] T10 `ValidationReport.gaps`; CLI'da raporlama, `--strict` kapısı, JSON çıktısı, dağılım
- [x] T11 Yönelim: görüntü, derinlik ve boyutlar Fotoğraflar'daki yönelimde (8 yönelim testi)
- [x] T12 `LabelFile`: diğer alanları koruyarak bölge yazma
- [x] T13 `testset-labeler` (FR-009)
- [x] T14 `TestSet/README.md` güncellemesi
- [ ] T15 Elle: `testset-labeler` ile gerçek bir Portre HEIC üzerinde konu ve nötr bölge işaretleme; yönelimin doğru göründüğünü kontrol etme

## Tutarlılık geçişi (2026-12-04, docs/spec-inceleme.md 6, 7, 9)

Kod 2026-12-04'te yazıldı (`ExtensionTests`, `ScreenshotSet`, `testset-labeler` Photo modu). Spec 05 SC-003 ölçümü CompositionKit `TestSetMeasureTests.spec05ScreenshotCrop`.

- [x] T16 `CoverageReport`: pozlama çiftlerini ve kompozisyon çiftlerini ayrı say (SC-004). Bir grup iki türün koşulunu da sağlıyorsa iki türde de sayılır. Testler: yalnız pozlama, yalnız kompozisyon, ikisi birden, tek kareli grup (çift değil).
- [x] T17 Kota tablosuna kompozisyon çifti satırı: 5 çiftin en az 3'ü (spec 00 açık soru 6 kararı).
- [x] T18 `LabelSchema`: isteğe bağlı `split` (`train` | `test`), geçersiz değer hatası; `TestSet` erişim noktasında varsayılan olarak yalnızca `test` (ve boş) kareler döner, eğitim kareleri ayrı bir çağrıyla istenir (FR-004). Testler: varsayılan filtre, açık `train` isteği, geçersiz değer, eski dosyaların `test` sayılması.
- [x] T19 Ekran görüntüsü seti (`TestSet/screenshots/`): `photo_region` dahil şema, ayrı dizin, doğrulama (sınır, alan), `testset-labeler`'da bölge işaretleme; spec 05 SC-003 ölçümünün bu setten okunması.
- [x] T20 `--json` çıktısına ve `TestSet/README.md`'ye yeni alanlar ve çift türleri.
