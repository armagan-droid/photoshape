# Spec 11 — Ayrıntılı tarif: örnek nasıl çekilmiş, adım adım

> `/speckit.specify` girdisi. Sürüm: **v1 (taslak)**. Bağımlılık: 05 (örnek, tarif kartı, ayarlar, özet), 04 (iskelet, ışık, `PhoneTilt`), 09 (işaretler), 10 (kişiler, kadraj sınıfı, vücut yönü, yükseklik işareti).
>
> **2026-12-20:** Geliştiricinin isteğiyle yazıldı: "Fotoğraf analizini daha da iyileştirmemiz lazım. Daha detaylı bir yönlendirme gerekiyor." Kapsam geliştiricinin seçimiyle dört grup: kişi ayrıntıları, mesafe ve lens, ışık ayrıntısı, konunun adı.

**Durum (2026-12-20):** Uygulandı: `CompositionKit.DetailReader` (okumalar), `DetailDetector` (Vision: yüz, ufuk, sınıflandırma, hayvan, netlik), `ExampleReading` (yeni satırlar, en fazla 5 sıralı adım), özet denetimi, uygulamada lensin örneği izlemesi, Ayrıntılar'da metre, eski örneklerin küçük resimden okunması; test seti şemasına spec 11 alanları. SC-001, SC-002 macOS'ta, SC-006 UI testinde geçiyor. SC-003, SC-004, SC-005 etiketli kareler olunca ölçülecek (henüz yok). Elle test listesi telefonda bekliyor. Constitution 2.5.0 işlendi (2026-12-20).

**Uygulama notları (2026-12-20):**
- Arka plan bulanıklığı, yalnızca deseni olan bölgelerde ince ayrıntının kaba yapıya oranıyla ölçülür. Düz bir masa ya da duvar "bulanık" sayılmaz, hiçbir şey söylenmez (uygulamanın kendi örneklerinde ilk ölçüm düz zemini bulanık sanıyordu).
- Uygulamanın kendi örnekleri çizim olduğu için konu adı ve ışık türü onlarda okunmaz; bu beklenen davranıştır.
- Ek okuma Mac'te örnek başına yaklaşık 30 ms sürdü; telefonda SC-007 ile ölçülecek.
- **İlk gerçek fotoğraflar (2026-12-21):** Açılış ekranının 7 CC0 fotoğrafı (spec 08 FR-005) macOS'ta okundu (`RealExampleTests`). Doğru: latte "Fincan", kedi, köpek, sahildeki kişi (bir kişi, tam boy, ayakta, göz hizası, gün batımı ışığı). Düzeltilen iki yanlış: stüdyodaki köpekler "eğik" okunuyordu (eğiklik artık yalnızca dışarıda), ağaçlı sokak "Bir araba" okunuyordu (özne yokken yalnızca genel ad). Açık kalan iki konu:
  - Işığın sertliği (spec 05 FR-013) yedi fotoğrafın yedisinde "sert" çıkıyor. Ölçüm, konunun içindeki dokuyu (köpük, tüy, yemek) gölge kenarı sanıyor; eşikler sentetik sahnelerle ayarlanmıştı. Düzeltmek için ışığı etiketli gerçek kareler gerekir (test seti `light_quality`); tahminle değiştirilmedi.
  - Tepeden çekilmiş masa fotoğrafında açı okunmadı ("Tepeden çekilmiş" yazmıyor).
- **Kişili gerçek fotoğraflar (2026-12-23):** Geliştiricinin yerel fotoğrafları (depoda yok) ve 5 yeni CC0 örnekle denendi. Düzeltilenler:
  - Yakın portrede iskelet bulunmuyor ve kişi nesne okunuyordu. Artık iskeletsiz bir yüz de kişidir (yüz karenin en az %15'i; %20'den büyükse "yakın"). Bakış yönü bu durumda yüzün dönüşünden okunur. Portrenin cildi de renk eşleştirmesinin dışında kalır.
  - Yüzü görünen ama iskeleti bulunmayan ikinci kişi sayılmıyordu; artık sayılır. Çok küçük yüzler (arka plan) sayılmaz.
  - Arkası dönük kişi "Kameraya dönük" okunuyordu; artık yalnızca yüz bulunduysa yazılır.
  - Düz bir yol fotoğrafı 5° ile "eğik" okunuyordu; eşik 8° oldu.
  - Açık kalan: yüzü görünmeyen bazı siluetlerde (12 numara) kişi bulunamıyor. Canlı yönlendirme hâlâ iskelete dayanır; yakın portre örneğinde kişi işareti çıkmaz.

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
| **Kamera** | "Yakın lensle çekilmiş." · "Kamera Yakın lense geçti." · "Yaklaşık 3 adım uzaktan." · "Bel hizasından çekilmiş." · "Arka plan bulanık." · "Kadraj bilerek eğik." · "Tepeden çekilmiş." (bugünkü açı satırı buraya taşınır) | EXIF lens, uzaklık tahmini, kameranın yüksekliği, arka plan netliği, ufuk |
| **Işık** | "Gün batımı ışığı." · "Pencere ışığı, soldan." · "Yüzün sağı aydınlık." · "Bulutlu gün, yumuşak ışık." · "Flaşla çekilmiş." | ışık türü, yüzdeki ışık, bugünkü yön ve karakter |
| **Aydınlık** | değişmez (spec 05) | |
| **Renk** | değişmez (spec 05) | |

### "Böyle çek": en fazla 5 adım, yapılacak sırayla

Bugün en fazla 3 madde var ve "en önemli olandan" sıralanıyor. Yeni kuralda en fazla **5** madde var. Maddeler kullanıcının **yapacağı sırayla** dizilir; her adım bir öncekinin üstüne kurulur:

1. **Lens:** "Yakın lense geç" (yalnızca kullanıcı lensi elle değiştirdiyse; kamera örnek seçilince kendiliğinden geçer)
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

  **Karar 3:** tahmin önce **yalnızca kartta** yazılır. Canlı yükseklik işaretine (spec 10) bağlanması, kişili fotoğraflarla yerelde yapılan ölçümde SC-004'ün yükseklik maddesi (en az %75 doğru) tuttuğunda açılır. O zaman hedef eklem örnekten okunan yükseklik olur: "diz hizası" okunduysa ufuk çizgisi dizlere gelene kadar "indir". O güne kadar spec 10'un bugünkü kuralı geçerlidir.
  **2026-12-25:** Canlı işaret bağlandı, ama vücut oranlarıyla değil, örneğin zemininden okunan ufukla (spec 10 "Örneğin kamera yüksekliği"). Kart, bu ölçümle çelişen yüksekliği yazmaz.
  İlk sürümde yalnızca vücut oranları kullanılır. Dikey çizgilerin yaklaşması ikinci adımdır: ölçüm vücut oranlarıyla tutmazsa eklenir.

### 2. Mesafe ve lens

- **Lens:** EXIF'teki 35 mm karşılığından en yakın lens düğmesi. Uygulamada üç düğme var: Geniş, Normal, Yakın (spec 01; Yakın, telefona göre 2x, 3x ya da 5x'tir). Kart düğmenin adını kullanır ("Yakın lensle çekilmiş"), çünkü kullanıcı ekranda o adı görür; "2x" yazmaz. Eşikler spec 05'in lens satırıyla aynıdır: 20 mm altı Geniş, 35 mm altı Normal, üstü Yakın. Telefonda Geniş yoksa Normal seçilir.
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
- **Kamerada (karar 1):** örnek seçilince kamera kendiliğinden örneğin lensine geçer ve kartın Kamera satırı "Kamera Yakın lense geçti." der. Kullanıcı lensi elle değiştirirse uygulama karışmaz: işaret çizilmez, lens geri alınmaz. Yalnızca kart, açıldığında "Yakın lense geç" adımını gösterir. Uygulama yeniden açılıp son örnekle geldiğinde de lens örneğinkine geçer.
- **Uzaklık Ayrıntılar'da (karar 2):** kartta adım yazar; Ayrıntılar'daki ölçümlerde metre olarak da durur ("≈ 2,3 m").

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
- **Eğik kadraj:** ufuk çizgisi belirgin olarak eğikse (8°'den fazla; 2026-12-23'e kadar 5°) ve bu güvenli okunduysa "Kadraj bilerek eğik" yazılır. Yalnızca dışarıda okunur (2026-12-21): içeride ve stüdyoda ufuk yoktur, Vision'ın orada bulduğu çizgi (masa kenarı, fon) ufuk değildir; ilk gerçek fotoğraflarda stüdyodaki üç köpek "eğik" okunuyordu. İlk sürümde yalnızca kartta. Örnekli modda bugün telefonun yana yatıklığı için bir işaret yok (spec 09'un düzlük işareti örneksiz moddadır), bu yüzden eğik örnekle çatışan bir işaret de yok. "Örnek gibi eğ" işareti yükseklikle aynı kuralla, ölçüm tutunca eklenir.

### 4. Konunun adı

- Görüntü telefonda sınıflandırılır: önce bütün kare, sonra öznenin kutusu. Etiketler **kısa, elle seçilmiş bir listeye** eşlenir:

  | Gruplar | Adlar |
  |---|---|
  | Kafe ve yemek | fincan/kahve, içecek, tabak/yemek, tatlı, ekmek |
  | Doğa ve canlılar | çiçek, bitki, köpek, kedi |
  | Diğer | kitap, bina, manzara, deniz, araba |

  Listede olmayan ya da güveni düşük etiket kullanılmaz; o zaman bugünkü gibi "Konu" denir.
- Özne bulunamadıysa yalnızca sahnenin genel adları (deniz, bina, manzara, bitki) kullanılır; karede bir yerde görülen belirli bir şey konu değildir (2026-12-21: park etmiş arabalı bir sokak "Bir araba" okunuyordu).
- Köpek ve kedi için hayvan tanıma kutusu özne kutusu olarak da kullanılır. Böylece hayvan, nesne saliency'sinden daha iyi bulunur.
- Kişi varsa kişi önce gelir: "İki kişi, bir köpek" gibi birleşik cümle yazılmaz. Kişi konudur, hayvan yazılmaz.
- Ad hem satırda ("Fincan, sağ altta.") hem adımda ("Fincanı sağ alta koy") kullanılır. Türkçe ad çekimleri (fincanı, tabağı) String Catalog'da cümle olarak durur; kodda ek birleştirilmez.
- Doğal dil özeti (spec 05 Hikâye 9) bu adı kullanabilir. Bugün özet denetimi (`SummaryChecker.problems`) konunun adını geçiren her özeti reddediyor (`namesSubject`), çünkü okuma adı bilmiyordu. Yeni kuralda kartta yazan ad özette serbesttir; başka bir ad yine reddedilir. Rakam yasağı (`hasDigits`) sürer: özet lensi ve uzaklığı rakamla söylemez.

## Öncelik (canlı kamera)

İlk sürümde spec 10'un tek işaret sırası değişmez. Lens işaretle değil kendiliğinden ayarlanır (karar 1); yükseklik ve eğim kartta kalır (karar 3). Ölçüm tutunca yükseklik işaretinin hedefi örnekten gelir ve örneğin eğimi telefon açısı maddesine eklenir.

## Kullanıcı senaryoları

### Hikâye 1 — Kişili örnek, tam tarif (P1)

1. **Verilen:** iPhone ile 2x lensle, bel hizasından, tam boy çekilmiş, ayakta ve yana dönük tek kişili bir örnek. **O zaman:** kart şunları yazar:
   - Konu: "Bir kişi, tam boy." "Ayakta, yarı yana dönük."
   - Kamera: "2x lensle çekilmiş." "Yaklaşık 5 adım uzaktan." "Bel hizasından çekilmiş."
   - Böyle çek: "2x'e geç" → "Yaklaşık 5 adım uzakta dur" → "Telefonu bel hizasına indir" → "Yarı yana dön".
2. **Verilen:** kamera Normal lensteyken bu örnek seçildi. **O zaman:** kamera Yakın lense geçer; Kamera satırı "Kamera Yakın lense geçti." der ve lens adımı yazılmaz.
3. **Verilen:** kullanıcı sonra Normal'e döndü. **O zaman:** uygulama lensi geri almaz. Kart açılınca ilk adım "Yakın lense geç" olur.

### Hikâye 2 — Ekran görüntüsü (P1)

1. **Verilen:** fotoğraf bilgisi olmayan bir ekran görüntüsü. **O zaman:** lens ve uzaklık yazılmaz, kamera lensi değiştirmez. Kişi ayrıntıları, yükseklik, ışık ve konu görüntüden okunduğu için yazılır.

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

1. **Verilen:** bilerek 15° eğik çekilmiş bir örnek. **O zaman:** "Kadraj bilerek eğik." yazılır. (Canlı işaret ölçüm tutunca, karar 3.)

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
- **FR-005:** Örnek analizi kayıtlı örnekte saklanır (spec 05 `ReferenceStore`). Asıl fotoğraf saklanmadığı için eski örnekler, kart ilk açıldığında küçük resimlerinden (300 piksel) bir kez okunur; kart bunu beklemez. Küçük resimde okunamayan satır yazılmaz. Uzaklık ve lens fotoğraf bilgisinden geldiği için eski örneklerde de doğrudur.
- **FR-006:** Örnek seçilince kamera örneğin lensine kendiliğinden geçer; kullanıcının sonraki lens seçimine karışılmaz (karar 1). Canlı yükseklik ve eğim işaretleri karar 3'e göre sonra gelir.
- **FR-007:** Örneğin işlenmesi spec 05 SC-001'in ≤ 2 sn sınırında kalır (iPhone 15'e denk yük; iPhone 17'de ölçülür, cihaz adıyla yazılır). Canlı analiz döngüsüne yeni bir Vision isteği eklenmez.
- **FR-008:** Bütün yeni cümleler String Catalog'da Türkçe ve İngilizcedir; konu adlarının çekimli halleri ayrı anahtarlardır.

## Test seti

Spec 00 şemasına isteğe bağlı alanlar eklenir:

| Alan | Değerler |
|---|---|
| `subject_name` | listedeki adlardan biri ya da `other` |
| `posture` | `standing` / `sitting` / `other` |
| `gaze` | `camera` / `left` / `right` / `down` / `away` |
| `shot_height` | `knee` / `waist` / `eye` / `above` (kameranın kişiye göre yüksekliği; spec 10'un `camera_height` alanı canlı karede telefonun doğru yüksekliğe göre yerini anlatır, ayrı alandır) |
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
- **SC-006 (UI testi):** Sabit bir örnek analiziyle kart yeni satırları ve en fazla 5 adımı gösterir. Yakın lensli örnek seçilince kamera Yakın lense geçer.
- **SC-007 (süre):** FR-007.

Test setinde yeterli kare yoksa ilgili SC atlanır ve raporlanır. 10'ar kare olunca zorunlu olur (spec 10 ile aynı kural).

## Elle test listesi

- [ ] Kendi çektiğin 2x tam boy fotoğraf: lens, uzaklık, yükseklik doğru mu
- [ ] Instagram ekran görüntüsü: lens ve uzaklık yazmıyor mu, gerisi mantıklı mı
- [ ] Kafede tepeden fincan: "Fincan" adı ve yeri doğru mu
- [ ] Pencere önü portre: "Pencere ışığı" ve yüzün aydınlık yanı doğru mu
- [ ] Gün batımı örneği: ışık türü doğru mu, adım "güneşi arkaya al" mı
- [ ] Normal lensteyken 2x örnek: kamera Yakın'a geçiyor, kart "Kamera Yakın lense geçti" diyor mu
- [ ] Elle Normal'e dönünce lens geri alınmıyor, kartta "Yakın lense geç" adımı çıkıyor mu
- [ ] Eğik örnek (dışarıda): kartta "Kadraj bilerek eğik" yazıyor mu
- [ ] Oturan grup: "Oturuyorlar" ve kişi sayısı doğru mu
- [ ] Örnek ekleme hâlâ 2 saniyenin altında mı

## Constitution

Yeni okumalar Apple'ın telefondaki araçlarıyla yapılır (I, V), sayılar 2.0.0'dan beri gösterilebilir (II), cümleler en fazla 6 kelimedir (VI).

İki nokta II'nin metnine dokunuyor. **Constitution 2.5.0 (MINOR), geliştiricinin onayıyla işlendi (2026-12-20):**
- II, kart maddesi: kartın altındaki adımlar "2–3 madde" yerine "en fazla 5 madde, yapılacak sırayla" olur. Okunanlar listesine lens, uzaklık, kişinin duruşu, ışığın türü ve konunun adı eklenir.
- II, yeni cümle: örnek seçilince uygulama lensi örneğinkine kendiliğinden geçirebilir. Bu, kullanıcıya ayar yaptırmamanın bir parçasıdır. Kullanıcı lensi elle değiştirirse uygulama onun seçimini geri almaz.
- **Gerekçe:** "Daha detaylı bir yönlendirme gerekiyor" (2026-12-20). Kart 2–3 maddeyle örneği yeniden çekmeye yetmiyor. Lensi kullanıcıya bırakmak teknik bir ayarı ona yaptırmak olurdu.

## Açık sorular

**Kapatılanlar (geliştiricinin kararları, 2026-12-20):**
1. **Lens:** otomatik geçer, kartta "Kamera Yakın lense geçti" yazar; kullanıcı elle değiştirirse uygulama karışmaz. (Kart düğmenin adını kullanır; düğmelerde "2x" yazmadığı için.)
2. **Uzaklık:** kartta adımla ("Yaklaşık 3 adım"); metre Ayrıntılar'da.
3. **Kameranın yüksekliği:** önce yalnızca kartta. Canlı işarete, kişili fotoğraflarla yerel ölçümde en az %75 doğru çıkınca bağlanır.
4. **Konu adları:** liste olduğu gibi kalır.
