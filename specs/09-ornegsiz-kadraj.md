# Spec 09 — Örneksiz kadraj: işaretlerle düzgün kare

> `/speckit.specify` girdisi. Sürüm: **v1**. Bağımlılık: 01, 04 (yönlendirme kanalı, `PhoneTilt`, `GuidanceStabilizer`), 05 ("Örneksiz çek"), 08 (vurgu rengi).
>
> **2026-12-06:** Geliştiricinin isteğiyle yazıldı. Örnek seçili değilken uygulama kadraj hakkında hiçbir şey söylemiyordu; ilk açılışta ya da aceleyle çeken kullanıcı uygulamanın asıl gücünü görmüyordu. Geliştiricinin kararı: yönlendirme bu modda **cümleyle değil, görüntünün üstündeki işaretlerle** verilir. Bu, Constitution II'deki "ok ve kısa cümle" kuralına bir istisnadır; Constitution 2.3.0 önerisi aynı değişiklikte (onay bekliyor).

## Ne ve neden

Örnek seçiliyken kadrajın ölçüsü örnektir (spec 04, 05). Örneksiz çekimde ölçü yoktur; ama bazı hatalar her fotoğrafta hatadır ve ölçülebilir: yamuk ufuk, kenardan kesilmiş tabak, karede kaybolan konu, kişinin eklem yerinden kesilmesi. Bu spec yalnızca bu tartışmasız hataları gösterir.

Bilerek **yapılmayanlar:**
- Üçte bir kuralı, "konuyu ortalama" gibi zevk kuralları. Yemek ve portrede ortalanmış kare çoğu zaman doğrudur; yanlış yönlendirme güveni bozar (Constitution III: kullanıcı şablona zorlanmaz).
- Ders, ipucu kartı, açıklama metni. Hedef kullanıcı okumak istemez.
- Sesli yönlendirme. Uygulama konuşmaz; VoiceOver kullanıcısı için işaretin anlamı erişilebilirlik metni olarak okunur.

## Neden işaret, neden cümle değil

Cümle okunmak ister; göz kareden ayrılır. İşaret, hatanın **kendisinin** üstünde durur: yamuk ufukta eğri bir çizgi, kesilen kenarda bir parıltı. Kullanıcı telefonu oynattıkça işaret değişir, düzelince kaybolur; okumadan anlaşılır. Apple Kamera'nın düzlük çizgisi aynı fikri kullanır, kullanıcı bu dili tanır.

## İşaretler

Hepsi vurgu rengiyle (spec 08 Hikâye 5) ince çizgidir; konunun üstünü kapatmaz. Aynı anda **en fazla bir işaret** görünür (Constitution II'deki "tek yönlendirme" kuralı). Sıra önem sırasıdır:

| # | Hata | İşaret | Düzelince |
|---|---|---|---|
| 1 | Telefon yana yatık (ufuk/masa kenarı eğri) | Ortada yatay bir çizgi, telefonun eğimi kadar eğik; iki ucunda kısa sabit çentik (hedef). | Çizgi çentiklerle hizalanır, kısa bir an kalınlaşır, kaybolur; hafif titreşim. |
| 2 | Tepeden çekimde telefon yere paralel değil | İki halka: biri ortada sabit, biri eğim yönünde kaymış. | Halkalar üst üste biner, kaybolur; hafif titreşim. |
| 3 | Konu bir kenardan kesiliyor | Kesilen kenarda, konunun taştığı uzunlukta parlayan kısa bir şerit. | Şerit söner. |
| 4 | Konu karede çok küçük | Konunun çevresinde dört köşe çizgisi, olması gereken boya doğru dışarı açılmış. | Köşeler konuya oturur, söner. |
| 5 | Kişi eklem yerinden kesiliyor (P2) | Kesilen kenarda, eklemin hizasında küçük bir makas çentiği; kenar boyunca güvenli kesim yerini gösteren kısa bir çizgi. | Çentik söner. |

Örnek seçiliyken bu işaretler görünmez; örneğin yönlendirmesi geçerlidir (spec 04).

## Kullanıcı senaryoları

### Hikâye 1 — Yatık telefon (P1)

**Kabul senaryoları**
1. **Verilen:** örnek seçili değil, telefon dik tutuluyor, yana yatıklık 2°–10° arası. **O zaman:** işaret 1 görünür.
2. **Verilen:** yatıklık 2°'nin altına iner. **O zaman:** işaret onaylanıp kaybolur (görsel + hafif titreşim).
3. **Verilen:** yatıklık 10°'nin üstünde. **O zaman:** işaret görünmez. Bu kadar eğik tutuş bilerek yapılmıştır; uygulama zorlamaz.

### Hikâye 2 — Tepeden çekim (P1)

**Kabul senaryoları**
1. **Verilen:** örnek seçili değil, telefon aşağı bakıyor ve yere paralelden 2°–20° sapıyor. **O zaman:** işaret 2 görünür.
2. **Verilen:** sapma 2°'nin altına iner. **O zaman:** onaylanıp kaybolur.
3. Sapma 20°'nin üstündeyse kullanıcı eğik çekiyordur; işaret görünmez.
4. Aşağı bakış açısı spec 04'teki `PhoneTilt.downwardAngle` ile ölçülür. Yana yatıklık (Hikâye 1) ve tepeden çekimde iki eksendeki sapma aynı yerçekimi vektöründen yeni hesaplanır.

### Hikâye 3 — Kesik konu (P1)

**Kabul senaryoları**
1. **Verilen:** bir nesne konusu var ve kutusu karenin **tek** bir kenarına değiyor. **O zaman:** işaret 3 o kenarda görünür.
2. **Verilen:** konu karşılıklı iki kenara birden değiyor (kareyi dolduran fincan). **O zaman:** işaret görünmez; bu bilerek yapılmış yakın çekimdir.
3. Kişi konusunda bu hikâye uygulanmaz; kişi için Hikâye 5 geçerlidir.

### Hikâye 4 — Kaybolan konu (P1)

**Kabul senaryoları**
1. **Verilen:** bir nesne konusu var ve karenin %6'sından azını kaplıyor. **O zaman:** işaret 4 görünür; köşeler konunun karenin yaklaşık %20'sini kaplayacağı boya açılır.
2. Sahne `cafe_interior` ya da kişi konusu ise işaret görünmez (mekân ve boydan kişi çekimi bilerek geniştir).

### Hikâye 5 — Eklem yerinden kesim (P2)

**Kabul senaryoları**
1. **Verilen:** kişi konusu var ve karenin alt, sol ya da sağ kenarı bir dirsek, bilek, diz ya da ayak bileği hizasından geçiyor (eklemin kenara uzaklığı kare boyunun %3'ünden az). **O zaman:** işaret 5 o kenarda görünür.
2. Güvenli kesim yeri, kenara en yakın iki eklemin ortasıdır (örneğin diz ile kalçanın ortası).
3. Baş üstünden kesim bu spec'te yoktur (yakın portrede doğru olabilir).

### Hikâye 6 — Hepsi tamam (P2)

1. **Verilen:** örnek seçili değil, konu var ve hiçbir işaret yok. **O zaman:** deklanşörün çevresinde kısa bir an tam bir halka belirip söner. Benzerlik yüzdesi yazılmaz (örnek yok).
2. Bu bir bilgi işaretidir; otomatik çekim yapmaz (Constitution II).

## Uç durumlar

- Hareket sensörü yoksa ya da veri gelmiyorsa işaret 1 ve 2 gösterilmez.
- Konu bulunamazsa işaret 3, 4, 5 gösterilmez; işaret 1 ve 2 sürer.
- Kullanıcı hatayı düzeltmeden 8 sn boyunca aynı işaret kalırsa işaret 20 sn gizlenir (spec 04 FR-008, "ısrar yok"; `GuidanceStabilizer` değerleri).
- Örneğin tarifi kartı açıkken işaretler görünmez (Constitution II).
- Önizlemeye basılı tutarak karşılaştırma sırasında işaretler görünmez.

## Fonksiyonel gereksinimler

- **FR-001:** Karar bir beyin modülüdür: CompositionKit `FreeFraming`. Girdi: yerçekimi vektörü, `Subject` (kutu, tür, iskelet), sahne türü. Çıktı: en önemli tek `GuidanceInstruction` ya da "hazır". macOS'ta test edilir.
- **FR-002:** `GuidanceInstruction` isteğe bağlı bir işaret taşır (`mark`): `level(roll)`, `flat(dx, dy)`, `edge(side, span)`, `size(target)`, `joint(side, at, safe)`. İşaret geometrisi beyinde hesaplanır; arayüz yalnızca çizer. Cümle anahtarı (`phraseKey`) kalır ve VoiceOver etiketi olarak kullanılır; ekranda yazılmaz.
- **FR-003:** Gösterim spec 04'ün `GuidanceStabilizer` kuralına uyar: tek işaret, en az 1 sn görünür, eşikte titremez, ısrar etmez.
- **FR-004:** İşaret çizgileri vurgu rengindedir, en az 1.5 pt kalınlığındadır ve koyu bir gölgeyle açık zeminde de görünür. "Hareketi azalt" açıksa hizalanma ve sönme animasyonsuz olur.
- **FR-005:** Eşikler (2°, 10°, 20°, %6, %20, %3) tek bir yerde sabit olarak tutulur; test seti ölçümüyle ayarlanır, düşürülürse gerekçe yazılır (Constitution, Geliştirme akışı 5).

## Başarı kriterleri

- **SC-001 (sentetik):** Yerçekimi vektörü dizilerinde işaret 1 ve 2 doğru yönü %100 gösterir, eşik çevresinde titremez.
- **SC-002 (sentetik):** Konu kutusu dizilerinde: tek kenara değen konu işaret 3, iki karşı kenara değen konu işaret yok, %6 altı nesne işaret 4, kişi ve `cafe_interior` işaret 4 yok.
- **SC-003 (test seti):** `composition_issue` etiketi `subject_cut` ya da `too_far` olan `split=test` karelerde ilgili işaret en az %80 çıkar; `composition = good` karelerde herhangi bir işaret en fazla %15 çıkar. Ölçüm, kayıtlı konu kutularıyla (`subject_region`) yapılır; canlı konu tespiti ayrıca ölçülmez.
- **SC-004 (UI testi):** Örneksiz modda sabit bir test sahnesiyle işaret görünür ve VoiceOver etiketi doğrudur; örnek seçilince işaret kaybolur.

## Elle test listesi

- [ ] iPhone 17: masada tepeden fincan ve tabak; yatık tutunca çizgi, düzelince titreşim
- [ ] Kenardan kesik tabak; geri çekilince şerit sönüyor mu
- [ ] Uzak küçük fincan; köşeler mantıklı boyda mı
- [ ] Kişi, dizden kesik kadraj (P2); çentik doğru kenarda mı
- [ ] Parlak beyaz masa üstünde işaretler okunuyor mu
- [ ] VoiceOver: işaret çıkınca anlamı okunuyor mu

## Açık sorular

1. İşaretlerin örnekli modda da cümlenin yerini alması istenir mi? Bu spec yalnızca örneksiz modu değiştirir; örnekli modda cümle + ok sürer. Cihaz denemesinden sonra karar verilir.
