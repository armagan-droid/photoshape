# Spec 11 — Ayrıntılı tarif: örnek nasıl çekilmiş, adım adım

> `/speckit.specify` girdisi. Sürüm: **v1 (taslak)**. Bağımlılık: 05 (örnek, tarif kartı, ayarlar, özet), 04 (iskelet, ışık, `PhoneTilt`), 09 (işaretler), 10 (kişiler, kadraj sınıfı, vücut yönü, yükseklik işareti).
>
> **2026-12-20:** Geliştiricinin isteğiyle yazıldı: "Fotoğraf analizini daha da iyileştirmemiz lazım. Daha detaylı bir yönlendirme gerekiyor." Kapsam geliştiricinin seçimiyle dört grup: kişi ayrıntıları, mesafe ve lens, ışık ayrıntısı, konunun adı.

**Durum (2026-12-20):** Taslak. Açık sorular kapanınca plan ve uygulama.

## Ne ve neden

Tarif kartı (spec 05 Hikâye 7) bugün örneği kaba çizgilerle anlatıyor: "Kişi kareyi dolduruyor, solda", "Işık soldan, yumuşak", açı ise yalnızca fincan ya da tabak gibi yuvarlak bir şey varsa. "Böyle çek" en fazla üç maddedir ve çoğu zaman "Biraz yaklaş", "Işığı soluna al" kadar geneldir. Kullanıcı örneği yeniden çekmek için asıl şunları bilmek istiyor:

- **Hangi lensle, ne kadar uzaktan?** Aynı kadraj 1x ile yakından ve 2x ile uzaktan çekildiğinde bambaşka görünür: yüz oranları ve arka planın büyüklüğü değişir.
- **Telefon nerede tutulmuş?** Diz hizasından, göz hizasından ya da yukarıdan.
- **Kişi nasıl durmuş?** Ayakta mı, oturuyor mu, yana mı dönük, nereye bakıyor? Kaç kişi var, kadraj nereden kesiyor?
- **Işık ne?** Gün batımı mı, pencere mi, bulutlu gün mü? Yüzün hangi tarafı aydınlık?
- **Konu ne?** "Özne sağda" değil, "Fincan sağ altta".

Uygulama bunların bir kısmını zaten biliyor ama kullanıcıya söylemiyor:
- Kadraj sınıfı ve vücut yönü spec 10'dan geliyor.
- Kişi sayısı `SubjectDetector.detectAll` ile bulunuyor.
- Lens fotoğraf bilgisinde (EXIF) yazıyor (spec 05 Hikâye 8). Ama yalnızca Ayrıntılar'da bir sayı olarak duruyor, adıma dönüşmüyor.

Geri kalanlar Apple'ın telefonda çalışan Vision araçlarıyla okunur (Constitution I ve V): yüz, ufuk çizgisi, görüntü sınıflandırma, hayvan tanıma.

**Ayrıntı nasıl gelir:** Cümleler uzamaz (Constitution VI: en fazla 6 kelime). Ayrıntı **daha çok ve daha isabetli satırla** ve **daha çok, sıralı adımla** gelir. Okunamayan şey yine hiç yazılmaz (spec 05 Hikâye 7.3); "belki" denmez.

Bilerek **yapılmayanlar:**
- Sahnenin 3B yapısı: "duvardan iki adım uzaklaş", "arka plandaki ağaç başından çıkıyor".
- Kişinin kimliği, yaşı, cinsiyeti, kıyafeti. Kişiler yalnızca sayı, duruş ve yön olarak anlatılır.
- Örneği çekenin yaptığı düzenlemeyi (filtre, kırpma) adım adım anlatmak. Renk ve ton zaten görünümle uygulanıyor (spec 03, 05).
- Uzun ya da serbest metin. Doğal dil özeti (spec 05 Hikâye 9) yeni okumaları da anlatabilir, ama kural aynı: yalnızca kartın söylediğini söyler.

## Kartın yeni hali

Satırlar konuya göre gruplanır. Her satır bir ya da birkaç kısa cümledir. Kart şu sırayla okunur: **Konu → Kamera → Işık → Aydınlık → Renk**. Okunamayan cümle yazılmaz. Bir satırın hiçbir cümlesi okunamadıysa satır da görünmez.

| Satır | Söyleyebileceği (örnek cümleler) | Kaynak |
|---|---|---|
| **Konu** | "Fincan, sağ altta." · "İki kişi, belden yukarı." · "Ayakta, yana dönük." · "Oturuyor, kameraya bakıyor." · "Gözler üst üçte birde." | konunun adı, kişi sayısı, kadraj sınıfı (spec 10), duruş, bakış, gözlerin yeri |
| **Kamera** | "2x lensle çekilmiş." · "Yaklaşık 3 adım uzaktan." · "Bel hizasından çekilmiş." · "Arka plan bulanık." · "Kadraj bilerek eğik." · "Tepeden çekilmiş." (bugünkü açı satırı buraya taşınır) | EXIF lens, uzaklık tahmini, kameranın yüksekliği, arka plan netliği, ufuk |
| **Işık** | "Gün batımı ışığı." · "Pencere ışığı, soldan." · "Yüzün sağı aydınlık." · "Bulutlu gün, yumuşak ışık." · "Flaşla çekilmiş." | ışık türü, yüzdeki ışık, bugünkü yön ve karakter |
| **Aydınlık** | değişmez (spec 05) | |
| **Renk** | değişmez (spec 05) | |

### "Böyle çek": en fazla 5 adım, yapılacak sırayla

Bugün en fazla 3 madde var ve "en önemli olandan" sıralanıyor. Yeni kuralda en fazla **5** madde var. Maddeler kullanıcının **yapacağı sırayla** dizilir; her adım bir öncekinin üstüne kurulur:

1. **Lens:** "2x'e geç" (kamera zaten geçtiyse yazılmaz, bkz. Açık soru 1)
2. **Mesafe:** "Üç adım geri çekil" / "Yaklaşık 3 adım uzakta dur"
3. **Telefonun yüksekliği:** "Telefonu bel hizasına indir"
4. **Kişinin duruşu:** "Yarı yana dön" · "Otur, kameraya bak" · nesnede "Fincanı sağ alta koy"
5. **Işık:** "Güneşi kişinin arkasına al" · "Pencereyi soluna al"

Örneği en çok belirleyen beş şey seçilir, sonra yapılma sırasına konur. Seçerken öncelik bugünkü kuraldır: önce açı ve yer, sonra ışık, en son renk. Hiçbir adım okunamadıysa "Taslağı takip et" kalır (bugünkü gibi).

## Okumalar

### 1. Kişi ayrıntıları

- **Kişi sayısı:** ön plandaki kişiler (spec 10 süzgeci). 1–6 arası sayıyla ("İki kişi"), 7 ve üstü "Kalabalık" olarak yazılır.
- **Kadraj:** yakın / belden yukarı / tam boy (spec 10 `framing`). Grupta en büyük kişiye göre.
- **Duruş:** ayakta / oturuyor; kalça, diz ve ayak bileğinin açısından bulunur. Eklemler görünmüyorsa yazılmaz (yakın kadrajda duruş yazılmaz).
- **Yön ve bakış:** vücut yönü spec 10'dan gelir (önden, yarı yana, yana, arkadan). Bakış yüzün dönüklüğünden okunur: kameraya / sola / sağa / aşağı. Yön ile bakış aynıysa tek cümle yazılır.
- **Gözlerin yeri:** gözler üst üçte bir çizgisine yakınsa "Gözler üst üçte birde", tam ortadaysa "Gözler ortada". Başka yerde ise yazılmaz.
- **Kameranın yüksekliği (kişiye göre):** diz hizası / bel hizası / göz hizası / yukarıdan. Örnekte telefonun eğimi kayıtlı değildir; yükseklik görüntüden tahmin edilir:
  - Tam boy kadrajda vücut oranlarının kısalmasından. Yukarıdan çekince bacaklar kısa, baş büyük görünür; aşağıdan çekince tersi.
  - Binalarda dikey çizgilerin birbirine yaklaşmasından. Aşağı doğru yaklaşıyorsa yukarıdan, yukarı doğru yaklaşıyorsa aşağıdan çekilmiştir.
  - Güven düşükse yazılmaz.

  Tahmin **canlı yükseklik işaretine de** bağlanır. Spec 10 bugün örnekte göz hizası okunduğunda kadraja göre bir hedef seçiyordu. Yeni kuralda hedef eklem örnekten okunan yüksekliktir: "diz hizası" okunduysa ufuk çizgisi dizlere gelene kadar "indir".

### 2. Mesafe ve lens

- **Lens:** EXIF'teki 35 mm karşılığından en yakın lens düğmesi: 0.5x / 1x / 2x / 3x / 5x. Hangi düğmelerin var olduğu `LensCatalog`'dan gelir; telefonda o lens yoksa en yakın olan söylenir.
  - EXIF yoksa (ekran görüntüsü, indirilen fotoğraf) lens yazılmaz. Lens tahmin edilmez.
  - Örnek bir telefonla çekilmediyse (`isPhone` false, ör. 85 mm portre objektifi) en yakın düğme söylenir ve "geri çekil" adımı uzaklığı telafi eder.
- **Uzaklık:** kişinin karedeki boyu, kadraj sınıfına göre bilinen ortalama ölçü (boy, omuz genişliği ya da baş) ve lensin görüş açısıyla tahmin edilir. Adıma çevrilir (1 adım ≈ 0,75 m) ve yuvarlanır:

  | Uzaklık | Yazılan |
  |---|---|
  | 1 adımdan az | "Çok yakından" |
  | 1–8 adım | "Yaklaşık N adım" |
  | 8 adımdan fazla | "Uzaktan" |

  Sahte bir kesinlik gösterilmez (spec 05 FR-021). Nesnede uzaklık yazılmaz; nesnelerin gerçek boyu bilinmez.
- **Arka plan netliği:** öznenin içi ile dışı arasındaki keskinlik farkından. Kişide `PersonMask`, nesnede saliency kutusu kullanılır. "Arka plan bulanık" ise adım uzaklıkla birleşir: "Kişiyi arka plandan uzaklaştır".
- **Canlı kamerada:** örneğin lensi şu anki lensten farklıysa, lens düğmesinin çevresinde bir halka çizilir. Bu tek işaret sırasında en öndedir, çünkü lens değişince yer, boy ve yükseklik işaretlerinin hepsi değişir (bkz. Öncelik). Açık soru 1 "otomatik geç" diye kapanırsa bu işaret yalnızca kullanıcı lensi elle değiştirdiğinde görünür.

### 3. Işık ayrıntısı

- **Işık türü:** renk sıcaklığı, kontrast, ışığın yönü, iç/dış mekân sınıfı ve EXIF flaşından. Bir sınıf ancak güvenliyse yazılır:

  | Tür | İpuçları |
  |---|---|
  | Gün batımı / altın saat | sıcak (≈ 4000 K altı), alçak ve yandan ya da arkadan ışık, dış mekân |
  | Pencere ışığı | iç mekân, tek yandan gelen güçlü ışık, ışıktan uzaklaştıkça hızla kararan arka plan |
  | Bulutlu gün / gölge | dış mekân, yumuşak, düşük kontrast, nötr-soğuk |
  | Gece / yapay ışık | karanlık, sıcak noktasal ışıklar |
  | Flaş | EXIF'te flaş patlamış |

- **Yüzdeki ışık:** yüz bulunursa yüzün iki yanağının parlaklığı karşılaştırılır. Fark belirginse "Yüzün sağı aydınlık" yazılır (sağ ve sol kullanıcının baktığı görüntüye göredir). Fark çok büyükse "Yüzde derin gölge" yazılır. Kişili örnekte bu bilgi bugünkü "Işık soldan" cümlesinden daha güvenilirdir ve onun yerine geçer.
- **Eğik kadraj:** ufuk çizgisi belirgin olarak eğikse (≈ 5°'den fazla) ve bu güvenli okunduysa "Kadraj bilerek eğik" yazılır. Canlı kamerada spec 04'ün "telefonu düzelt" işareti bu örnekte örneğin eğimine göre çalışır: eğik örnekte düz tutmak hata değil, örnekten farklı olmaktır.

### 4. Konunun adı

- Görüntü telefonda sınıflandırılır: önce bütün kare, sonra öznenin kutusu. Etiketler **kısa, elle seçilmiş bir listeye** eşlenir:

  | Gruplar | Adlar |
  |---|---|
  | Kafe ve yemek | fincan/kahve, içecek, tabak/yemek, tatlı, ekmek |
  | Doğa ve canlılar | çiçek, bitki, köpek, kedi |
  | Diğer | kitap, bina, manzara, deniz, araba |

  Listede olmayan ya da güveni düşük etiket kullanılmaz; o zaman bugünkü gibi "Konu" denir.
- Köpek ve kedi için hayvan tanıma kutusu özne kutusu olarak da kullanılır. Böylece hayvan, nesne saliency'sinden daha iyi bulunur.
- Kişi varsa kişi önce gelir: "İki kişi, bir köpek" gibi birleşik cümle yazılmaz. Kişi konudur, hayvan yazılmaz.
- Ad hem satırda ("Fincan, sağ altta.") hem adımda ("Fincanı sağ alta koy") kullanılır. Türkçe ad çekimleri (fincanı, tabağı) String Catalog'da cümle olarak durur; kodda ek birleştirilmez.
- Doğal dil özeti (spec 05 Hikâye 9) bu adı kullanabilir. Bugün özet denetimi (`SummaryChecker.problems`) konunun adını geçiren her özeti reddediyor (`namesSubject`), çünkü okuma adı bilmiyordu. Yeni kuralda kartta yazan ad özette serbesttir; başka bir ad yine reddedilir. Rakam yasağı (`hasDigits`) sürer: özet lensi ve uzaklığı rakamla söylemez.

## Öncelik (canlı kamera)

Spec 10'un tek işaret sırasının başına bir madde eklenir, ikinci madde genişler:

1. **Lens** (örneğin lensi farklıysa; yalnızca örnekli mod)
2. Yatık telefon, yere paralel değil (spec 09). Örnekli modda telefonun açısı (spec 04) **ve örneğin eğimi**.
3. Yükseklik (spec 10; hedef örnekten okunan yükseklik)
4. Kişiyi kareye al
5. Yerleşim (spec 10)
6. Poz
7. Eklem yerinden kesim
8. Işık (spec 04; kişili örnekte yüzdeki ışığa göre)

## Kullanıcı senaryoları

### Hikâye 1 — Kişili örnek, tam tarif (P1)

1. **Verilen:** iPhone ile 2x lensle, bel hizasından, tam boy çekilmiş, ayakta ve yana dönük tek kişili bir örnek. **O zaman:** kart şunları yazar:
   - Konu: "Bir kişi, tam boy." "Ayakta, yarı yana dönük."
   - Kamera: "2x lensle çekilmiş." "Yaklaşık 5 adım uzaktan." "Bel hizasından çekilmiş."
   - Böyle çek: "2x'e geç" → "Yaklaşık 5 adım uzakta dur" → "Telefonu bel hizasına indir" → "Yarı yana dön".
2. **Verilen:** aynı örnek seçili, kamera 1x'te. **O zaman:** lens düğmesinin çevresinde halka görünür. Kullanıcı 2x'e geçince halka kalkar, spec 10'un işaretleri başlar.
3. **Verilen:** kullanıcı 2x'te, telefon göz hizasında. **O zaman:** yükseklik işareti bel hizasını hedefler ve "indir" der.

### Hikâye 2 — Ekran görüntüsü (P1)

1. **Verilen:** fotoğraf bilgisi olmayan bir ekran görüntüsü. **O zaman:** lens ve uzaklık yazılmaz, lens halkası çıkmaz. Kişi ayrıntıları, yükseklik, ışık ve konu görüntüden okunduğu için yazılır.

### Hikâye 3 — Kafe örneği (P1)

1. **Verilen:** tepeden çekilmiş, sağ altta bir fincan. **O zaman:**
   - Konu: "Fincan, sağ altta."
   - Kamera: "Tepeden çekilmiş."
   - Böyle çek: "Telefonu tepeden tut" → "Fincanı sağ alta koy" → ışık adımı.
2. **Verilen:** sınıflandırma fincandan emin değil. **O zaman:** "Konu sağ altta" yazılır; yanlış bir ad yazılmaz.

### Hikâye 4 — Işık türü (P2)

1. **Verilen:** gün batımında, güneş kişinin arkasındayken çekilmiş örnek. **O zaman:** Işık satırı "Gün batımı ışığı." "Işık arkadan." der. Adım "Güneşi kişinin arkasına al" olur.
2. **Verilen:** pencere önünde, yüzün bir yanı aydınlık portre. **O zaman:** "Pencere ışığı." "Yüzün solu aydınlık." Adım "Pencereyi soluna al" olur.

### Hikâye 5 — Grup ve oturan kişiler (P2)

1. **Verilen:** üç kişinin oturduğu, belden yukarı bir örnek. **O zaman:** "Üç kişi, belden yukarı." "Oturuyorlar." Duruş adımı "Oturun" olur. Kişi sayısı kadar çemberi spec 10 zaten çiziyor.

### Hikâye 6 — Eğik kadraj (P3)

1. **Verilen:** bilerek 15° eğik çekilmiş bir örnek. **O zaman:** "Kadraj bilerek eğik." yazılır. Canlı kamerada telefon düz tutulunca "örnek gibi eğ" işareti çıkar, eğince söner.

## Uç durumlar

- **Örnek çizim ya da illüstrasyon:** sınıflandırma ve yüz okuması güvensiz kalır, satırlar görünmez. Bugünkü okumalar sürer.
- **Aynada çekilmiş fotoğraf (ayna selfiesi):** lens EXIF'ten doğru gelir, ama yön ve ışık sağ-sol ters olabilir. Bilinmez, olduğu gibi okunur.
- **Ön kamerayla çekilmiş örnek:** EXIF lensi ön kameradır. Uygulama yalnızca arka kamerayı kullandığı için lens adımı yazılmaz; uzaklık "Çok yakından" çıkar.
- **Çok kişi (7+):** "Kalabalık." Duruş ve bakış yazılmaz.
- **Yüz yarıya kadar gölgede ya da arkadan ışıkta silüet:** yüzdeki ışık yazılmaz. "Işık arkadan" yazılır.
- **Telefonda lens yok (2x örnek, telefonun en uzunu 1x+dijital):** "2x'e geç" yine yazılır; kamera dijital yakınlaştırmayla 2x verir (`LensCatalog` bugünkü davranış).

## Fonksiyonel gereksinimler

- **FR-001:** Kart satırları Konu, Kamera, Işık, Aydınlık, Renk olarak gruplanır. Bugünkü Açı satırı Kamera'ya taşınır. Okunamayan cümle ve satır yazılmaz.
- **FR-002:** "Böyle çek" en fazla 5 madde içerir. Maddeler bu bölümdeki önceliğe göre seçilir ve yapılma sırasına (lens → mesafe → yükseklik → duruş → ışık) konur. Her cümle iki dilde en fazla 6 kelimedir.
- **FR-003:** Yeni okumalar (kişi sayısı, duruş, bakış, gözlerin yeri, kameranın yüksekliği, lens, uzaklık, arka plan, ışık türü, yüzdeki ışık, eğik kadraj, konunun adı) beyinde, saf ve deterministik fonksiyonlardır ve macOS'ta test edilir. Vision çağrıları yalnızca girdiyi (yüz, ufuk, sınıf etiketleri, hayvan kutusu) üretir (Constitution IV).
- **FR-004:** Her okumanın bir güven eşiği vardır. Eşiğin altında okuma yoktur.
- **FR-005:** Örnek analizi kayıtlı örnekte saklanır (spec 05 `ReferenceStore`). Eski örnekler, yeniden açıldığında arka planda bir kez yeniden okunur; kart bunu beklemez.
- **FR-006:** Canlı kamerada lens halkası, örneğin eğimine göre telefon açısı ve örnekten okunan yüksekliğe göre yükseklik işareti uygulanır (Öncelik).
- **FR-007:** Örneğin işlenmesi spec 05 SC-001'in ≤ 2 sn sınırında kalır (iPhone 15'e denk yük; iPhone 17'de ölçülür, cihaz adıyla yazılır). Canlı analiz döngüsüne yeni bir Vision isteği eklenmez.
- **FR-008:** Bütün yeni cümleler String Catalog'da Türkçe ve İngilizcedir; konu adlarının çekimli halleri ayrı anahtarlardır.

## Test seti

Spec 00 şemasına isteğe bağlı alanlar eklenir:

| Alan | Değerler |
|---|---|
| `subject_name` | listedeki adlardan biri ya da `other` |
| `posture` | `standing` / `sitting` / `other` |
| `gaze` | `camera` / `left` / `right` / `down` / `away` |
| `camera_height` | spec 10'daki alan genişler: `knee` / `waist` / `eye` / `above` |
| `light_type` | `golden` / `window` / `overcast` / `night` / `flash` / `other` |
| `face_light` | `left` / `right` / `even` |
| `tilted` | `true` / `false` |

Kişili kareler spec 10'daki karara göre yerelde kalır, depoya girmez. Nesne ve manzara kareleri depoya girebilir (depo herkese açık; yüz görünmeyen kareler).

## Başarı kriterleri

- **SC-001 (sentetik, macOS):** Sentetik iskelet ve girdilerle her okuma doğru sınıfı verir. Eşiğin altında okuma çıkmaz. Adımlar sıralı, en fazla 5 ve her cümle ≤ 6 kelimedir. Aynı girdi her zaman aynı kartı verir.
- **SC-002 (EXIF, macOS):** Bilinen EXIF'li dosyalarda lens düğmesi %100 doğru; EXIF yoksa lens ve uzaklık yazılmaz.
- **SC-003 (test seti):** Konu adı yazıldığında en az %90 doğru (yanlış ad, adsızlıktan kötüdür). Adı olan karelerin en az %50'sinde ad yazılır.
- **SC-004 (test seti, yerel):**
  - Kameranın yüksekliği yazıldığında en az %75 doğru (bir kademe kayma yanlış sayılır). Tam boy kişili karelerin en az %50'sinde yazılır.
  - Duruş ve bakış yazıldığında en az %85 doğru.
  - Uzaklık, kayıtlı ölçümü olan karelerde ±1 adım içinde en az %70.
- **SC-005 (test seti):** Işık türü yazıldığında en az %80 doğru. Yüzdeki ışığın tarafı en az %85 doğru.
- **SC-006 (UI testi):** Sabit bir örnek analiziyle kart yeni satırları ve 5 adımı gösterir; lens farklıyken halka görünür, aynı lenste görünmez.
- **SC-007 (süre):** FR-007.

Test setinde yeterli kare yoksa ilgili SC atlanır ve raporlanır. 10'ar kare olunca zorunlu olur (spec 10 ile aynı kural).

## Elle test listesi

- [ ] Kendi çektiğin 2x tam boy fotoğraf: lens, uzaklık, yükseklik doğru mu
- [ ] Instagram ekran görüntüsü: lens ve uzaklık yazmıyor mu, gerisi mantıklı mı
- [ ] Kafede tepeden fincan: "Fincan" adı ve yeri doğru mu
- [ ] Pencere önü portre: "Pencere ışığı" ve yüzün aydınlık yanı doğru mu
- [ ] Gün batımı örneği: ışık türü doğru mu, adım "güneşi arkaya al" mı
- [ ] 1x'teyken 2x örnek: lens halkası çıkıyor, 2x'e geçince kalkıyor mu
- [ ] Eğik örnek: düz tutunca işaret, eğince sönüyor mu
- [ ] Oturan grup: "Oturuyorlar" ve kişi sayısı doğru mu
- [ ] Örnek ekleme hâlâ 2 saniyenin altında mı

## Constitution

Değişiklik gerekmiyor (taslağın değerlendirmesi):
- Yeni okumalar Apple'ın telefondaki araçlarıyla yapılır (I, V).
- Sayılar 2.0.0'dan beri gösterilebilir (II).
- Lens halkası tek işaret kuralına uyar (II). Lens düğmesi zaten çekim kontrolleri listesindedir.
- Cümleler en fazla 6 kelimedir (VI).

Açık soru 1 "otomatik geç" diye kapanırsa durum değişebilir. Uygulamanın lensi kendiliğinden değiştirmesi II'ye ("Kullanıcı hiçbir teknik ayar yapmaz") uygundur. Ama kullanıcının seçtiği bir kontrolü uygulamanın değiştirmesi olduğu için ilke metninde bir cümleyle netleştirilmesi önerilir (PATCH, 2.4.1).

## Açık sorular

1. **Lens: otomatik mi, işaretle mi?** Örnek 2x ile çekildiyse kamera örnek seçilince kendiliğinden 2x'e mi geçsin, yoksa düğmede halka mı görünsün?
   - **Önerim:** otomatik geçsin, kartta "Kamera 2x'e geçti" yazsın. Kullanıcı elle değiştirirse uygulama ona karışmaz, yalnızca halka görünür. Teknik ayarı kullanıcıya bırakmamak ürünün vaadi.
2. **Uzaklığı adımla mı, metreyle mi?** **Önerim:** adım ("Yaklaşık 3 adım"). Çekerken metreyi kimse ölçmez, adım atar. Ayrıntılar'da metre de yazılabilir.
3. **Kameranın yüksekliği güvenilmez olabilir.** Görüntüden yükseklik tahmini en zor okuma. Test setinde SC-004'ü tutturamazsa ne olacak? **Önerim:** yalnızca kartta yazılsın, canlı işarete bağlanması SC-004 tuttuğunda açılsın (bayrakla).
4. **Konu adları listesi** yeterli mi? Eklemek ya da çıkarmak istediğin konu var mı (ör. "manzara" yerine "deniz", "dağ"; "bebek", "evcil hayvan")?
