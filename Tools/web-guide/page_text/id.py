"""Indonesian for page_text/en.py, and the other new sentences of the pages (UI). Exercise names stay English."""

# Lines of the app that read better with words of their own.
NAMES = {'Drive your elbows to your back pockets': 'Tarik siku ke arah saku belakang',
         'Carry': 'Membawa beban',
         'Heels up, back straight': 'Ganjal tumit, punggung lurus',
         '%d exercises in the app use this move': '%d gerakan di aplikasi memakai gerakan dasar ini',
         'Shins': 'Otot tulang kering',
         'REAL LIFT': 'LATIHAN DI GYM',
         'See when friends train, cheer them on and keep a streak together.': 'Lihat kapan temanmu latihan, semangati mereka, dan jaga hari latihan beruntun bersama.'}

LESSONS = {
    'squat': dict(
        title='Cara Squat yang Benar & Kesalahannya dalam Sinar-X | MUSQ',
        h1='Cara melakukan squat',
        desc='Squat dalam sinar-X: kaki menapak penuh, lutut searah jari kaki, duduk ke belakang seperti ke kursi. Lihat akibatnya kalau lutut masuk atau punggung membungkuk.',
        intro='Kamu melakukan squat setiap kali duduk lalu berdiri. Video ini memperlihatkan gerakan itu pada tulang dan otot: paha depan dan bokong mengangkat badan, sementara punggung tetap lurus seperti tongkat.',
        steps=['Berdiri di depan kursi, kaki kira-kira selebar bahu, jari kaki sedikit mengarah ke luar.',
               'Duduk ke belakang sampai menyentuh kursi, lalu dorong lantai menjauh dan berdiri. Lakukan 2 atau 3 set, masing-masing 8 sampai 10 repetisi.',
               'Kalau sudah terasa stabil, singkirkan kursinya. Lalu pegang dumbel ringan di depan dada, seperti pada Goblet Squat.'],
        faqs=[('Bolehkah lutut melewati jari kaki saat squat?',
               'Boleh. Yang penting, lutut searah dengan jari kaki dan seluruh telapak kaki tetap menapak di lantai. Seberapa jauh lutut maju tergantung pada kaki dan pergelangan kakimu.'),
              ('Kenapa lutut masuk ke dalam saat squat?',
               'Sering kali karena beban terlalu berat atau telapak kaki miring ke dalam. Pakai beban yang lebih ringan, jaga seluruh telapak kaki tetap menapak, dan dorong lutut ke luar seperti meregangkan karet.'),
              ('Kenapa tumit terangkat saat squat?',
               'Pergelangan kaki yang kaku sering jadi penyebabnya. Untuk sementara, letakkan tumit di atas pelat tipis, dan lenturkan pergelangan kaki dengan Knee-to-Wall Ankle Mobilization sebelum squat.')]),
    'bracing': dict(
        title='Cara Mengencangkan Core (Bracing) Saat Angkat Beban | MUSQ',
        h1='Cara mengencangkan core (bracing)',
        desc='Bracing dalam sinar-X: tulang rusuk di atas panggul, tarik napas sampai sekeliling pinggang mengembang, kencangkan, embuskan pelan. Lihat benar dan salahnya.',
        intro='Bracing, atau mengencangkan core, menjaga punggung tetap diam saat menahan beban. Kamu menarik napas sampai sekeliling pinggang mengembang, lalu mengencangkannya seolah akan menerima pukulan, sehingga tulang belakang ditopang dari semua sisi.',
        steps=['Berdiri tegak dengan tulang rusuk segaris di atas panggul dan letakkan kedua tangan di sekeliling pinggang.',
               'Tarik napas sampai tangan terdorong ke luar di bagian depan, samping, dan belakang. Lalu kencangkan pinggang sampai terasa menekan tangan.',
               'Embuskan napas pelan dengan pinggang tetap kencang. Ulangi sampai lima napas, lalu kencangkan core dengan cara yang sama sebelum setiap repetisi.'],
        faqs=[('Apakah bracing sama dengan menarik perut ke dalam?',
               'Tidak, justru hampir kebalikannya. Menarik perut ke dalam mengecilkan pinggang dan menghilangkan penyangga punggung. Saat bracing, pinggang mendorong ke luar secara merata ke segala arah.'),
              ('Haruskah menahan napas saat mengangkat beban?',
               'Tidak perlu. Jaga core tetap kencang dan embuskan napas pelan saat mengerahkan tenaga. Kalau kamu punya tekanan darah tinggi atau gangguan jantung, atau sedang hamil, jangan pernah menahan napas saat mengangkat beban.'),
              ('Gerakan apa saja yang butuh bracing?',
               'Setiap gerakan dengan beban berat dimulai dengan bracing: squat, deadlift, press, dan row. Plank adalah cara sederhana untuk melatihnya tanpa beban.')]),
    'hip-hinge': dict(
        title='Hip Hinge: Cara Menekuk Pinggul yang Benar (Sinar-X) | MUSQ',
        h1='Cara melakukan hip hinge',
        desc='Pelajari hip hinge pada kerangka yang bergerak: tekuk di pinggul, dorong ke belakang, jaga punggung lurus dan tulang kering tegak. Lalu tambahkan barbel.',
        intro='Hip hinge, atau tekuk pinggul, adalah cara membungkuk untuk mengambil sesuatu tanpa membuat punggung membulat. Pinggul bergerak ke belakang, lutut tetap sedikit ditekuk, dan yang terasa adalah bagian belakang paha, bukan punggung bawah.',
        steps=['Berdiri satu langkah pendek di depan dinding, membelakangi dinding.',
               'Dorong pinggul ke belakang sampai menyentuh dinding. Jaga punggung tetap lurus dan tulang kering hampir tegak.',
               'Kencangkan bokong untuk berdiri tegak. Lakukan 2 atau 3 set, masing-masing 10 repetisi, dan berdirilah sedikit lebih jauh dari dinding saat sudah terasa lebih mudah.'],
        faqs=[('Apa bedanya hip hinge dan squat?',
               'Pada hip hinge, pinggul bergerak ke belakang dan lutut hanya sedikit ditekuk. Pada squat, pinggul dan lutut menekuk bersamaan dan kamu turun seperti duduk di antara kedua kaki.'),
              ('Seberapa rendah sebaiknya turun?',
               'Berhenti saat terasa regangan di paha belakang. Turun lebih rendah dari itu biasanya berasal dari punggung yang membulat, bukan dari pinggul.'),
              ('Bagaimana cara mengecek apakah punggung membulat?',
               'Pegang tongkat di sepanjang punggung sehingga menyentuh kepala, punggung atas, dan tulang ekor. Kalau tongkat terlepas dari salah satunya saat kamu membungkuk, berarti punggungmu membulat.')]),
    'push-forward': dict(
        title='Teknik Push Up & Bench Press yang Benar dalam Sinar-X | MUSQ',
        h1='Dorong ke depan: push-up dan bench press',
        desc='Push-up dan bench press dalam satu video: badan satu garis, perut dan bokong kencang, siku 45–60 derajat. Lihat akibat panggul turun dan siku melebar.',
        intro='Mendorong pintu sampai terbuka, push-up, dan bench press adalah gerakan yang sama. Dada, bahu depan, dan triseps yang mendorong, dan sudut siku menentukan nyaman tidaknya bahu.',
        steps=['Letakkan tangan di dinding atau bangku. Makin tinggi posisi tangan, makin mudah.',
               'Bentuk satu garis dari kepala sampai tumit, kencangkan perut dan bokong, dan jaga siku 45 sampai 60 derajat dari badan.',
               'Dorong menjauh dan jangkau sedikit lebih jauh di akhir. Kalau sudah bisa 10 repetisi dengan rapi, turunkan posisi tangan.'],
        faqs=[('Berapa sudut siku terbaik untuk push-up dan bench press?',
               'Sekitar 45 sampai 60 derajat dari badan. Kalau siku terbuka lurus ke samping 90 derajat, bahu jadi terjepit.'),
              ('Kenapa panggul turun saat push-up?',
               'Karena perut dan bokong mengendur. Kencangkan keduanya sebelum menekuk lengan. Kalau panggul masih turun, letakkan tangan di bangku sampai kamu bisa menjaga garis lurusnya.'),
              ('Sebaiknya belajar push-up atau bench press dulu?',
               'Push-up. Gerakan ini tidak butuh alat dan mengajarkan sudut siku yang sama. Bench press adalah gerakan yang sama, hanya sambil berbaring telentang.')]),
    'push-overhead': dict(
        title='Overhead Press dalam Sinar-X: Posisi Siku & Punggung | MUSQ',
        h1='Dorong ke atas kepala: overhead press',
        desc='Overhead press dalam sinar-X: lengan bawah tegak, siku 30 derajat ke depan, core kencang, dan tulang belikat berputar naik di posisi atas.',
        intro='Menaruh kotak di rak tinggi adalah overhead press. Bahu dan triseps mendorong, dan tulang belikat berputar naik bersama lengan supaya tidak ada yang terjepit.',
        steps=['Pegang gagang sapu di depan tulang selangka, pergelangan tangan tepat di atas siku.',
               'Bawa siku sekitar 30 derajat ke depan, kencangkan core, lalu dorong lurus ke atas, tepat di atas kaki.',
               'Di puncak gerakan, jangkau ke atas, lalu turunkan perlahan. Lakukan 2 atau 3 set, masing-masing 10 repetisi, sebelum mengganti gagang sapu dengan barbel.'],
        faqs=[('Kenapa punggung melengkung saat mendorong ke atas kepala?',
               'Biasanya karena beban terlalu berat atau core belum dikencangkan. Kurangi beban, kencangkan bokong dan core, baru dorong.'),
              ('Di mana seharusnya posisi siku?',
               'Sedikit di depan badan, sekitar 30 derajat ke depan, dengan lengan bawah tegak. Saat press di depan kepala, siku yang ditarik ke belakang bahu membuat sendi terjepit.'),
              ('Perlukah mengangkat bahu di posisi atas?',
               'Di puncak gerakan, jangkau ke atas supaya tulang belikat berputar naik bersama lengan. Hanya saja, jangan memulai dorongan dengan mengangkat bahu: jaga bahu tetap turun sampai lengan sudah bergerak naik.')]),
    'pull-toward-you': dict(
        title='Teknik Row dalam Sinar-X: Mulai dari Tulang Belikat | MUSQ',
        h1='Tarik ke arahmu: gerakan row',
        desc='Row dilihat dari belakang: duduk tegak, tulang belikat dulu, baru lengan, kembali pelan. Lihat kenapa punggung tidak terlatih kalau hanya lengan yang menarik.',
        intro='Menarik pintu sampai tertutup dan semua row di gym adalah gerakan yang sama. Tulang belikat yang memulai, lengan yang menuntaskan. Urutan itulah yang membuat punggung bekerja.',
        steps=['Pasang karet resistansi setinggi dada, pegang dengan lengan lurus, lalu duduk atau berdiri tegak.',
               'Rapatkan tulang belikat tanpa menekuk siku. Lakukan 8 tarikan kecil seperti ini.',
               'Sekarang tambahkan lengan: tulang belikat dulu, baru siku ke belakang. Saat kembali, biarkan tulang belikat bergeser ke depan perlahan.'],
        faqs=[('Kenapa row terasa di lengan, bukan di punggung?',
               'Karena siku menekuk sebelum tulang belikat bergerak. Pakai beban yang lebih ringan dan mulai setiap repetisi dengan tulang belikat, seolah menjepit pulpen di antaranya.'),
              ('Bolehkah condong ke belakang saat row?',
               'Condong sedikit boleh. Yang tidak boleh adalah berayun maju mundur, karena akhirnya punggung bawah yang bekerja.'),
              ('Tarikannya ke arah mana?',
               'Ke arah perut atau tulang rusuk bawah, dengan siku bergerak lurus ke belakang.')]),
    'pull-down': dict(
        title='Teknik Lat Pulldown & Pull Up yang Benar (Sinar-X) | MUSQ',
        h1='Tarik ke bawah: lat pulldown dan pull-up',
        desc='Lat pulldown: tulang belikat turun dulu, condong ke belakang 10–30 derajat, palang ke dada atas, kembali pelan. Lihat otot sayap bekerja dan dua kesalahan umum.',
        intro='Menarik pintu gulung ke bawah, lat pulldown, dan pull-up dimulai dengan cara yang sama: tulang belikat turun sebelum lengan menekuk. Setelah itu, otot sayap menarik siku ke arah saku belakang.',
        steps=['Menggantung di palang, atau pegang palang mesin pulldown dengan lengan lurus.',
               'Tanpa menekuk siku, tarik bahu menjauh dari telinga, lalu biarkan naik lagi. Lakukan 8 kali.',
               'Lalu tarik sepenuhnya: tulang belikat dulu, siku ke arah saku belakang, palang ke dada atas.'],
        faqs=[('Perlukah menarik palang ke belakang leher?',
               'Tarik palang ke dada atas, di depan badan. Di belakang leher, bahu berada di posisi yang tertekan tanpa mendapat manfaat apa pun.'),
              ('Seberapa jauh condong ke belakang saat lat pulldown?',
               'Sekitar 10 sampai 30 derajat, dari pinggul, dengan punggung lurus. Kamu boleh condong sedikit lagi saat palang turun, tapi jangan mengayun untuk memulai repetisi.'),
              ('Belum bisa pull-up. Latihan apa yang sebaiknya dilakukan?',
               'Lat Pulldown mengajarkan lintasan yang sama dengan beban yang lebih ringan dari berat badanmu. Di latihan ini pun, mulai setiap repetisi dengan tulang belikat, dan tambah beban sedikit demi sedikit.')]),
    'lunge': dict(
        title='Cara Lunges yang Benar agar Tidak Goyah (Sinar-X) | MUSQ',
        h1='Cara melakukan lunge',
        desc='Lunges yang benar dalam sinar-X: kaki di dua rel, turun lurus seperti lift, dorong lewat tumit depan. Lihat kenapa badan goyah dan ke mana bebannya berpindah.',
        intro='Lunge adalah gerakan berlutut lalu bangkit lagi, kaki kiri dan kanan bergantian. Bokong dan paha depan yang bekerja, dan jarak antara kedua kaki menentukan apakah badan goyah atau tidak.',
        steps=['Berpegangan pada dinding atau rak. Langkahkan satu kaki ke belakang dan jaga jarak kedua kaki selebar pinggul, seolah berada di dua rel.',
               'Turun lurus sampai lutut belakang tepat di atas lantai, dada tetap tegak.',
               'Dorong lewat tumit depan untuk berdiri. Lakukan 8 kali di tiap sisi, lalu coba tanpa berpegangan.'],
        faqs=[('Kenapa keseimbangan hilang saat lunge?',
               'Kemungkinan kedua kakimu berada di satu garis, seperti meniti tali. Jaga jaraknya selebar pinggul saat melangkah.'),
              ('Apakah reverse lunge lebih ringan bagi lutut?',
               'Melangkah ke belakang lebih ringan bagi lutut daripada melangkah ke depan, jadi cocok sebagai lunge pertamamu.'),
              ('Serendah apa sebaiknya turun?',
               'Sampai lutut belakang tepat di atas lantai. Kalau saat ini masih terlalu dalam, berhentilah lebih tinggi dan jaga tumit depan tetap menapak.')]),
    'rotation': dict(
        title='Cara Memutar Badan yang Benar (Rotasi) dalam Sinar-X | MUSQ',
        h1='Cara memutar badan: rotasi batang tubuh',
        desc='Rotasi yang benar: panggul dan bahu berputar bersama, tumit belakang terangkat, badan tegak dulu. Lihat bagian mana yang menahan tekanan saat panggul terkunci.',
        intro='Memutar badan untuk menyerahkan sesuatu kepada orang di sebelahmu adalah rotasi. Panggul, batang tubuh, dan tumit belakang berputar bersamaan, dan otot perut samping menjadi remnya.',
        steps=['Berdiri tegak, lengan lurus ke depan, kedua tangan menyatu.',
               'Berputar ke satu sisi dengan panggul dan bahu bersamaan. Biarkan tumit belakang terangkat dan ikut berputar.',
               'Kembali perlahan, lalu ganti sisi. Lakukan 8 kali ke tiap arah, lalu coba dengan kabel berbeban ringan.'],
        faqs=[('Haruskah panggul tetap diam saat memutar badan?',
               'Tidak, kalau kamu berputar sambil berdiri dengan beban. Saat panggul terkunci, punggung bawah menahan seluruh tekanannya. Putaran kecil untuk pemanasan, seperti Standing Trunk Rotation, berbeda: gerakannya tanpa beban dan berasal dari tulang rusuk.'),
              ('Kenapa harus berdiri tegak dulu?',
               'Memutar punggung yang membungkuk dengan beban akan menekan dan memuntir bantalan tulang belakang (diskus). Tegakkan badan dulu, seolah tali menarik kepala ke atas, lalu berputar.'),
              ('Otot apa yang memutar batang tubuh?',
               'Otot perut samping, yang disebut oblik. Otot ini juga memperlambat putaran, jadi gerakan kembali harus sama pelannya dengan gerakan berputar.')]),
    'carry': dict(
        title='Farmer’s Walk (Farmer’s Carry): Teknik dalam Sinar-X | MUSQ',
        h1='Cara membawa beban',
        desc='Farmer’s walk: berdiri tegak, bahu turun, langkah pendek dan teratur. Lihat akibat satu tas berat pada tulang belakang dan otot mana yang menjagamu tetap tegak.',
        intro='Membawa belanjaan pulang juga termasuk latihan. Dengan bahu turun dan badan tegak seperti tiang, genggaman, perut, dan punggung atas bekerja di setiap langkah.',
        steps=['Pegang satu beban di tiap tangan. Sebelum langkah pertama, berdiri tegak dan turunkan bahu.',
               'Berjalan dengan langkah pendek dan teratur selama 20 sampai 30 detik, dan jaga beban tetap diam.',
               'Istirahat, lalu ulangi tiga kali. Nanti, bawa satu beban di satu sisi dan jaga badan tetap sama tegaknya.'],
        faqs=[('Seberapa berat beban untuk farmer’s carry?',
               'Cukup berat sampai genggaman mulai kewalahan di langkah-langkah terakhir, tetapi cukup ringan agar badan tetap tegak. Kalau badan condong, bahu terangkat, atau beban berayun, kurangi bebannya.'),
              ('Farmer’s carry melatih otot apa saja?',
               'Genggaman dan lengan bawah, punggung atas, perut, dan kaki. Kalau hanya membawa satu beban, otot perut di sisi lain bekerja paling keras untuk menjaga badan tetap tegak.'),
              ('Apakah bahu perlu diangkat?',
               'Tidak. Mengangkat bahu dan membungkuk membuat leher dan punggung atas lelah lebih dulu. Biarkan bahu turun dan jaga dada tetap terbuka.')]),
}

ZONES = {
    'warm-up': dict(
        title='Pemanasan Dinamis: 14 Gerakan Sebelum Latihan (3D) | MUSQ',
        h1='Gerakan pemanasan dinamis',
        desc='Empat belas gerakan pemanasan dinamis: ayunan kaki, putaran lengan, hip hinge, cat-cow, dan lainnya. Lihat satu per satu pada model 3D dan susun pemanasanmu.',
        intro='Pemanasan dinamis menghangatkan sendi dan otot yang akan kamu bebani. Pilih empat sampai enam gerakan yang cocok dengan latihan hari ini dan lakukan masing-masing selama 30 sampai 60 detik.',
        faqs=[('Berapa lama sebaiknya pemanasan?',
               'Lima sampai sepuluh menit cukup untuk sebagian besar latihan: beberapa gerakan pemanasan, lalu satu atau dua set ringan dari gerakan pertamamu.'),
              ('Pemanasan apa yang cocok sebelum squat?',
               'Hip Hinge, Knee-to-Wall Ankle Mobilization, Adductor Rock-Back, dan Lateral Leg Swings menyiapkan pinggul, pergelangan kaki, dan paha dalam. Lanjutkan dengan satu set squat ringan.'),
              ('Pemanasan apa yang cocok sebelum latihan dorong?',
               'Arm Circles, Wall Angels, dan Open Book membuka dada dan menggerakkan bahu. Setelah itu, dorong barbel kosong atau dumbel ringan.')]),
    'shoulders': dict(
        title='Peregangan Leher dan Bahu: 4 Gerakan pada Model 3D | MUSQ',
        h1='Peregangan leher dan bahu',
        desc='Empat peregangan untuk leher, trapezius atas, bahu belakang, dan rotator cuff dalam 3D, dengan petunjuk, durasi tahan, dan otot yang seharusnya terasa meregang.',
        intro='Empat peregangan ini untuk bagian yang terasa kencang setelah bekerja di meja dan setelah latihan: sisi dan belakang leher, bagian belakang bahu, dan rotator cuff. Bergeraklah pelan dan pakai tenaga yang sangat ringan pada leher.',
        faqs=[('Sekuat apa tarikan saat meregangkan leher?',
               'Hampir tidak perlu ditarik. Letakkan tangan di kepala dan biarkan berat tangan yang bekerja. Regangannya harus terasa ringan, tidak menusuk dan tidak sampai kesemutan.'),
              ('Bolehkah meregangkan leher setiap hari?',
               'Boleh. Peregangan lembut yang ditahan 30 detik tidak masalah dilakukan setiap hari. Kalau nyeri bertahan berminggu-minggu atau menjalar ke lengan, periksakan diri ke dokter.'),
              ('Kapan sebaiknya meregangkan bahu?',
               'Setelah latihan atau di hari istirahat. Sebelum latihan dorong, pilih pemanasan dinamis, seperti Arm Circles dan Wall Angels.')]),
    'chest-arms': dict(
        title='Peregangan Dada, Biseps, Triseps & Lengan Bawah (3D) | MUSQ',
        h1='Peregangan dada dan lengan',
        desc='Lima peregangan untuk dada, bahu depan, biseps, triseps, dan lengan bawah dalam 3D, dengan petunjuk, durasi tahan, dan otot yang seharusnya terasa meregang.',
        intro='Setelah latihan dorong atau latihan tarik, dada dan lengan yang paling dulu terasa kencang. Untuk dada dan biseps, kamu hanya butuh tiang rak. Sisanya bisa dilakukan di mana saja.',
        faqs=[('Kenapa peregangan dada terasa di bagian depan bahu?',
               'Kemungkinan siku terlalu tinggi, atau badan berputar terlalu jauh. Jaga siku setinggi bahu dan kurangi sedikit putarannya, maka regangannya berpindah ke dada.'),
              ('Bagaimana meregangkan lengan bawah setelah latihan tarik?',
               'Dengan Wrist Flexor & Extensor Stretch: lengan lurus, tarik jari ke belakang, lalu tekuk pergelangan tangan dengan telapak menghadap badan. Lakukan pada kedua lengan.'),
              ('Perlukah meregangkan dada sebelum bench press?',
               'Jangan pakai peregangan yang ditahan lama. Lakukan pemanasan dengan Arm Circles dan beberapa set ringan, lalu regangkan dada setelah latihan.')]),
    'back-core': dict(
        title='Peregangan Punggung Bawah, Atas & Otot Sayap (3D) | MUSQ',
        h1='Peregangan punggung dan core',
        desc='Sepuluh peregangan untuk otot sayap, punggung atas dan bawah, perut, dan oblik: child’s pose, cobra, thread the needle, dead hang, dan lainnya, pada model 3D.',
        intro='Sepuluh cara memanjangkan otot yang jadi kencang karena row, pulldown, dan deadlift. Mulai di matras dengan Child’s Pose dan Thread the Needle, lalu pakai bangku, palang, atau rak untuk otot sayap.',
        faqs=[('Peregangan apa yang bagus untuk punggung bawah yang kaku?',
               'Double Knee-to-Chest dan Child’s Pose. Keduanya membuat punggung bawah membulat dengan lembut, tanpa beban. Kalau nyeri menjalar ke kaki atau terus kambuh, berhenti dan periksakan diri ke dokter.'),
              ('Bagaimana cara meregangkan otot sayap?',
               'Julurkan lengan ke atas kepala dan dorong pinggul ke belakang, seperti pada Kneeling Bench Lat Stretch dan Racked-Bar Lat Stretch. Untuk meregangkan tiap sisi secara bergantian, pakai Child’s Pose with Side Reach.'),
              ('Berapa lama sebaiknya menggantung di palang?',
               'Mulai dengan 10 sampai 20 detik dan tambah waktunya sedikit demi sedikit. Pakai pijakan untuk meraih palang, jangan melompat, dan jaga bahu tetap sedikit aktif.')]),
    'glutes': dict(
        title='Peregangan Bokong & Pinggul: Pigeon, Figure-4, 90/90 | MUSQ',
        h1='Peregangan bokong dan pinggul',
        desc='Tujuh peregangan bokong dan pinggul luar sambil berbaring, duduk, dan berdiri: pigeon pose, figure-4, 90/90, dan putaran tulang belakang, pada model 3D.',
        intro='Bokong terasa kencang setelah squat, hip thrust, dan seharian duduk di kursi. Pilih peregangan yang pas dengan ruang yang kamu punya: di matras, di bangku, atau berdiri di samping dinding.',
        faqs=[('Lutut sakit saat Pigeon Pose. Apa gantinya?',
               'Figure-4 Glute Stretch, sambil berbaring telentang. Peregangan ini mengenai otot yang sama dan tidak membebani lutut.'),
              ('Bisakah meregangkan bokong di meja kerja?',
               'Bisa. Seated Figure-4 Stretch bisa dilakukan di kursi apa pun yang kokoh: pergelangan kaki di atas paha satunya, punggung lurus, condong ke depan dari pinggul.'),
              ('Seberapa sering sebaiknya meregangkan pinggul?',
               'Dua atau tiga hari seminggu adalah awal yang baik, 30 detik per sisi sebanyak satu sampai tiga putaran. Setiap hari pun boleh selama tetap nyaman.')]),
    'hip-flexors': dict(
        title='Peregangan Hip Flexor & Paha Depan dalam 3D | MUSQ',
        h1='Peregangan fleksor pinggul dan kuadriseps',
        desc='Peregangan hip flexor setengah berlutut, paha depan sambil berdiri, dan couch stretch pada model 3D, dengan petunjuk supaya punggung tidak melengkung.',
        intro='Duduk berjam-jam dan banyak squat membuat bagian depan pinggul terasa kencang. Tiga peregangan ini memanjangkan fleksor pinggul (hip flexor) dan kuadriseps (paha depan). Kencangkan dulu bokong di sisi kaki yang sedang diregangkan, lalu bergerak ke depan.',
        faqs=[('Kenapa regangannya terasa di punggung bawah?',
               'Karena punggung yang melengkung, bukan pinggul yang membuka. Miringkan panggul ke belakang, kencangkan bokong di sisi kaki belakang, dan kurangi sedikit gerakan majunya.'),
              ('Mana yang terbaik untuk pemula?',
               'Half-Kneeling Hip Flexor Stretch. Couch Stretch adalah yang paling kuat dari ketiganya, jadi simpan untuk nanti.'),
              ('Lutut sakit saat berlutut. Apa yang bisa membantu?',
               'Letakkan bantalan atau handuk terlipat di bawah lutut, atau ganti dengan Standing Quad Stretch.')]),
    'adductors': dict(
        title='Peregangan Paha Dalam: Butterfly, Frog, Straddle (3D) | MUSQ',
        h1='Peregangan paha dalam',
        desc='Enam peregangan paha dalam (adduktor), dari butterfly yang lembut sampai frog dan deep squat hold, pada model 3D dengan petunjuk dan durasi tahan.',
        intro='Paha dalam (adduktor) yang lebih lentur memberi lutut ruang untuk mengikuti arah jari kaki saat squat. Mulai dengan Butterfly Stretch dan Standing Side Lunge Stretch. Lanjutkan ke Frog dan Straddle kalau keduanya sudah terasa mudah.',
        faqs=[('Apakah peregangan paha dalam membantu squat?',
               'Bisa. Kalau lutut masuk ke dalam atau kamu tidak bisa turun rendah, paha dalam yang kaku mungkin salah satu penyebabnya. Deep Squat Hold melatih langsung posisi rendah itu.'),
              ('Perlukah menekan lutut ke bawah saat Butterfly Stretch?',
               'Tidak. Duduk tegak dan biarkan lutut turun sendiri. Kalau ditekan, otot justru mengencang untuk melawan.'),
              ('Bagaimana cara masuk ke Frog Stretch secara bertahap?',
               'Mulai dengan kedua lutut lebih rapat, lalu geser pinggul perlahan ke belakang. Di lantai yang keras, letakkan handuk di bawah lutut.')]),
    'hamstrings': dict(
        title='Peregangan Hamstring (Paha Belakang): 6 Cara dalam 3D | MUSQ',
        h1='Peregangan hamstring',
        desc='Enam peregangan hamstring sambil berbaring, duduk, dan berdiri, pada model 3D yang bergerak. Tekuk dari pinggul supaya terasa di kaki, bukan di punggung.',
        intro='Hamstring (paha belakang) meregang saat pinggul menekuk, bukan saat punggung membulat. Jaga punggung tetap memanjang di keenam peregangan ini, dan kamu akan merasakannya tanpa harus menjangkau jauh.',
        faqs=[('Peregangan hamstring mana yang terbaik untuk pemula?',
               'Supine Hamstring Stretch. Kamu berbaring telentang, tali menahan kaki, dan lantai menjaga punggung tetap rata.'),
              ('Haruskah lutut lurus?',
               'Lurus atau sedikit ditekuk, dua-duanya bisa. Kalau tarikannya terasa di belakang lutut, bukan di otot, tekuk lutut sedikit.'),
              ('Kenapa hamstring selalu terasa kencang?',
               'Kadang hamstring lelah atau lemah, bukan pendek. Regangkan setelah latihan, dan latih dalam rentang penuhnya dengan gerakan seperti Romanian Deadlift.')]),
    'calves': dict(
        title='Peregangan Betis dan Tulang Kering dalam 3D | MUSQ',
        h1='Peregangan betis dan tulang kering',
        desc='Peregangan betis di dinding dan pijakan, plus tulang kering di bangku, dalam 3D. Pergelangan kaki yang lentur membuat squat lebih rendah dengan tumit menapak.',
        intro='Betis yang kaku menarik tumit lepas dari lantai saat squat. Dua dari peregangan ini memanjangkan betis, satu lagi mengenai bagian depan tulang kering.',
        faqs=[('Lutut sebaiknya lurus atau ditekuk saat peregangan betis?',
               'Lutut lurus meregangkan otot betis yang besar, lutut ditekuk meregangkan otot yang lebih dalam di bawahnya. Lakukan Wall Calf Stretch dengan kedua cara kalau pergelangan kakimu kaku.'),
              ('Seberapa sering sebaiknya meregangkan betis?',
               'Setiap hari boleh: 30 detik per sisi, satu sampai tiga putaran. Betis paling mudah melentur saat badan sudah hangat.'),
              ('Apakah peregangan betis membantu squat?',
               'Kalau tumitmu terangkat, sering kali iya. Sebelum squat, tambahkan Knee-to-Wall Ankle Mobilization.')]),
}

UI = {
    'A stretch feels tight, not sharp. If it hurts, ease off or stop.':
        'Peregangan terasa kencang, bukan menusuk. Kalau terasa sakit, kurangi regangannya atau berhenti.',
    'After you lift':
        'Setelah latihan',
    'Are the stretches in the app free?':
        'Apakah peregangan di aplikasi gratis?',
    'Back and core':
        'Punggung dan core',
    'Basic Movement Patterns for Lifting: 10 X-Ray Lessons | MUSQ':
        'Gerakan Dasar Latihan Beban: 10 Pelajaran Sinar-X | MUSQ',
    'Basic movement patterns: common questions':
        'Pola gerakan dasar: pertanyaan umum',
    'Before training, use drills that keep moving, such as leg swings and arm circles: they warm the joints you are about to load. Save the still holds for after, or for a rest day. A long hold right before heavy lifting can leave the muscle a little weaker for a while.':
        'Sebelum latihan, pilih pemanasan dinamis, seperti ayunan kaki dan putaran lengan, supaya sendi yang akan kamu bebani jadi hangat. Simpan peregangan yang ditahan diam untuk setelah latihan atau hari istirahat. Peregangan yang ditahan lama tepat sebelum mengangkat beban berat bisa membuat otot sedikit lebih lemah untuk sementara.',
    'Before you lift':
        'Sebelum latihan',
    'Calves and shins':
        'Betis dan tulang kering',
    'Chest and arms':
        'Dada dan lengan',
    'Drag the lifter to turn it.':
        'Seret model untuk memutarnya.',
    'Easier ways into the moves. They come with MUSQ Premium and Pro.':
        'Cara yang lebih mudah untuk mulai menguasai gerakannya. Ada di MUSQ Premium dan Pro.',
    'Exercise names stay in English.':
        'Nama gerakan tetap dalam bahasa Inggris.',
    'Exercises':
        'Gerakan',
    'Exercises built on this move':
        'Gerakan yang memakai gerakan dasar ini',
    'Find the muscle that feels tight and watch the stretch on a moving 3D body. The orange muscle is the one you should feel.':
        'Cari otot yang terasa kencang, lalu lihat peregangannya pada model 3D yang bergerak. Otot berwarna oranye itulah yang seharusnya terasa meregang.',
    'Footer':
        'Menu bawah',
    'Foundations':
        'Dasar-Dasar',
    'Foundations · free x-ray course':
        'Dasar-Dasar · kursus sinar-X gratis',
    'Foundations · move {n} of {all}':
        'Dasar-Dasar · gerakan {n} dari {all}',
    'Free 3D form guides':
        'Panduan teknik 3D gratis',
    'Glutes and hips':
        'Bokong dan pinggul',
    'Good after these lifts':
        'Cocok setelah gerakan berikut',
    'Good before these lifts':
        'Cocok sebelum gerakan berikut',
    'Gym Stretches and Warm-Up Drills by Muscle, in 3D | MUSQ':
        'Peregangan dan Pemanasan Gym per Otot, dalam 3D | MUSQ',
    'Hamstrings':
        'Hamstring',
    'Hip flexors and quads':
        'Fleksor pinggul dan kuadriseps',
    'How long should I hold a stretch?':
        'Berapa lama peregangan sebaiknya ditahan?',
    'How to practice it':
        'Cara melatihnya',
    'How to stretch':
        'Cara melakukan peregangan',
    'In a squat the knees and hips bend together and you sit down between your feet. In a hip hinge the hips travel back, the knees stay soft and the shins stay close to upright. The Back Squat is the first, the Romanian Deadlift the second.':
        'Pada squat, lutut dan pinggul menekuk bersamaan dan kamu turun seperti duduk di antara kedua kaki. Pada hip hinge (tekuk pinggul), pinggul bergerak ke belakang, lutut hanya sedikit ditekuk, dan tulang kering tetap hampir tegak. Contoh yang pertama adalah Back Squat, contoh yang kedua Romanian Deadlift.',
    'In the MUSQ app each lesson plays on a 3D body you can turn and zoom, and it opens the exercises built on the move. The course has {n} free lessons there.':
        'Di aplikasi MUSQ, setiap pelajaran tampil pada model 3D yang bisa kamu putar dan perbesar, dan dari sana kamu bisa langsung membuka gerakan yang memakai gerakan dasar itu. Di aplikasi, kursus ini berisi {n} pelajaran gratis.',
    'In {n} languages':
        'Dalam {n} bahasa',
    'Inner thighs':
        'Paha dalam',
    'Learn the base move first':
        'Pelajari gerakan dasarnya dulu',
    'Learn them in this order. Each has its own film, with the right form, the common mistake and a way to practice it.':
        'Pelajari sesuai urutan ini. Setiap gerakan punya videonya sendiri, lengkap dengan teknik yang benar, kesalahan umum, dan cara melatihnya.',
    'MUSQ for iPhone and iPad':
        'MUSQ untuk iPhone dan iPad',
    'MUSQ on {name}':
        'MUSQ di {name}',
    'Main':
        'Menu utama',
    'Most holds in MUSQ last 30 seconds a side. Common guidelines for adults are 10 to 30 seconds, two to four times, on two or three days a week.':
        'Sebagian besar peregangan di MUSQ ditahan 30 detik per sisi. Pedoman umum untuk orang dewasa adalah 10 sampai 30 detik, dua sampai empat kali, dua atau tiga hari seminggu.',
    'MUSQ is a free iPhone app with {n} gym exercises on a 3D lifter, x-ray lessons, stretches and a daily plan. Try {g} free 3D form guides here.':
        'MUSQ adalah aplikasi iPhone gratis dengan {n} gerakan gym pada model 3D, pelajaran sinar-X, peregangan, dan rencana harian. Coba {g} panduan teknik 3D gratis di sini.',
    'MUSQ on iPhone: {what}':
        'MUSQ di iPhone: {what}',
    'MUSQ puts {n} exercises on a 3D lifter you can turn, teaches the basic moves in x-ray, and keeps your meals, steps and workouts on one page a day. Free to download.':
        'MUSQ menampilkan {n} gerakan pada model 3D yang bisa kamu putar, mengajarkan gerakan dasar lewat sinar-X, dan merangkum makanan, langkah, serta latihanmu di satu halaman setiap hari. Gratis diunduh.',
    'MUSQ reads your steps, sleep and workouts if you allow it, and never writes to Apple Health.':
        'MUSQ membaca langkah, tidur, dan latihanmu jika kamu mengizinkannya, dan tidak pernah menulis ke Apple Health.',
    'More free lessons in the app':
        'Pelajaran gratis lainnya di aplikasi',
    'More stretches by muscle':
        'Peregangan lain per otot',
    'More than exercises':
        'Lebih dari sekadar gerakan',
    'Moves you make every day':
        'Gerakan yang kamu lakukan setiap hari',
    'Neck and shoulders':
        'Leher dan bahu',
    'Never into pain':
        'Jangan sampai terasa sakit',
    'Next move':
        'Gerakan berikutnya',
    'Previous move':
        'Gerakan sebelumnya',
    'Pull':
        'Tarik',
    'Push':
        'Dorong',
    'Real screens from MUSQ on iPhone. Every exercise, the Foundations course, your plan and your log are free. What needs Premium or Pro says so.':
        'Tampilan asli MUSQ di iPhone. Semua gerakan, kursus Dasar-Dasar, rencana, dan catatan latihanmu gratis. Yang butuh Premium atau Pro diberi keterangan.',
    'See all the stretches':
        'Lihat semua peregangan',
    'See how to do them':
        'Lihat cara melakukannya',
    'See the whole app':
        'Lihat seluruh isi aplikasi',
    'See what’s inside':
        'Lihat isinya',
    'Should I stretch before or after a workout?':
        'Peregangan sebaiknya sebelum atau sesudah latihan?',
    'Show or hide the key tips':
        'Tampilkan atau sembunyikan tips utama',
    'Squat, bracing, hip hinge, push, pull, lunge, rotation and carry: ten short x-ray films show right and wrong form on the bones and muscles. Free from MUSQ.':
        'Squat, bracing, hip hinge, dorong, tarik, lunge, rotasi, dan membawa beban: sepuluh video sinar-X pendek, teknik benar dan salah pada tulang dan otot. Gratis.',
    'Squat, hip hinge, push, pull, lunge, rotation and carry, with a braced trunk under all of them. Push and pull each have two directions, forward and overhead, toward you and down, so this course counts ten moves.':
        'Squat, hip hinge, dorong, tarik, lunge, rotasi, dan membawa beban, semuanya bertumpu pada core yang kencang. Dorong dan tarik masing-masing punya dua arah: dorong ke depan dan ke atas kepala, tarik ke arah badan dan ke bawah. Karena itu, kursus ini menghitung sepuluh gerakan.',
    'Start here':
        'Mulai dari sini',
    'Start with the squat':
        'Mulai dari squat',
    'Start with the warm-ups':
        'Mulai dari pemanasan',
    'Step, turn, carry':
        'Langkah, putar, bawa',
    'Stretch afterwards':
        'Peregangan setelahnya',
    'Stretches':
        'Peregangan',
    'Stretches for the muscles you train':
        'Peregangan untuk otot yang kamu latih',
    'Stretching: common questions':
        'Peregangan: pertanyaan umum',
    'Stuck on a move? Try a training tip':
        'Kesulitan di satu gerakan? Coba tips latihan',
    'The app':
        'Aplikasi',
    'The orange muscle is the one you should feel. A stretch feels tight, not sharp: if it hurts, ease off or stop.':
        'Otot berwarna oranye itulah yang seharusnya terasa meregang. Peregangan terasa kencang, bukan menusuk: kalau terasa sakit, kurangi regangannya atau berhenti.',
    'The pictures show version {v}, which is on its way to the App Store.':
        'Gambar menampilkan versi {v}, yang segera hadir di App Store.',
    'The squat, then bracing, then the hip hinge. Together they teach you to load your legs and hips while your back stays straight, and the later moves build on that.':
        'Squat, lalu bracing (mengencangkan core), lalu hip hinge (tekuk pinggul). Ketiganya mengajarkan cara membebani kaki dan pinggul dengan punggung tetap lurus, dan gerakan berikutnya dibangun di atas dasar itu.',
    'They come with MUSQ Pro, with a timer for each side and a 3D body you can turn. The exercises in 3D and the Foundations lessons are free.':
        'Peregangan ada di MUSQ Pro, dengan timer untuk tiap sisi dan model 3D yang bisa kamu putar. Gerakan dalam 3D dan pelajaran Dasar-Dasar gratis.',
    'Train with friends':
        'Latihan bersama teman',
    'Use the holds. Ease in, breathe slowly and stay for the time shown, then change sides.':
        'Pakai peregangan yang ditahan. Masuk ke posisinya perlahan, bernapas pelan, dan tahan selama waktu yang tertera, lalu ganti sisi.',
    'Use the warm-up drills. Keep moving for the whole time instead of holding the end position.':
        'Pakai gerakan pemanasan. Terus bergerak selama waktu yang tertera, jangan menahan posisi akhir.',
    'Warm-up drills':
        'Gerakan pemanasan',
    'Watch it in x-ray':
        'Lihat dalam sinar-X',
    'Watch the ten moves':
        'Tonton sepuluh gerakannya',
    'What are the basic movement patterns?':
        'Apa saja pola gerakan dasar?',
    'What does the app add to these films?':
        'Apa tambahannya di aplikasi dibanding video ini?',
    'What is the difference between a squat and a hip hinge?':
        'Apa bedanya squat dan hip hinge?',
    'Which move should I learn first?':
        'Gerakan mana yang sebaiknya dipelajari dulu?',
    'X-ray lesson, {s} seconds, free':
        'Pelajaran sinar-X, {s} detik, gratis',
    'X-ray view of the body: {name}':
        'Tampilan sinar-X tubuh: {name}',
    'Yellow limbs show the common mistake right next to the correct form. With MUSQ Premium.':
        'Lengan dan kaki berwarna kuning menunjukkan kesalahan umum tepat di samping teknik yang benar. Ada di MUSQ Premium.',
    'You already make these moves: sitting down, picking up a bag, pushing a door. Learn them once and most gym lifts feel familiar. Each film shows the bones and the working muscles, right in green, wrong in amber.':
        'Kamu sudah melakukan gerakan ini setiap hari: duduk, mengangkat tas, mendorong pintu. Pelajari sekali, dan sebagian besar gerakan di gym langsung terasa akrab. Setiap video memperlihatkan tulang dan otot yang bekerja: hijau untuk yang benar, kuning untuk yang salah.',
    'basic moves in x-ray →':
        'gerakan dasar dalam sinar-X →',
    'exercises in 3D →':
        'gerakan dalam 3D →',
    'exercises use these moves':
        'gerakan memakai gerakan dasar ini',
    'minutes in all':
        'menit totalnya',
    'on a moving 3D body':
        'pada model 3D yang bergerak',
    'short films':
        'video pendek',
    'stretches and warm-ups →':
        'peregangan dan pemanasan →',
    '{name} in x-ray: right and wrong form':
        '{name} dalam sinar-X: teknik benar dan salah',
    '{name} on a 3D body, stretching the {target}':
        '{name} pada model 3D, meregangkan {target}',
    '{name}: common questions':
        '{name}: pertanyaan umum',
    '{n} drills':
        '{n} gerakan pemanasan',
    '{n} exercises in 3D, x-ray lessons, guided stretches and one page a day for your meals, steps and workouts. MUSQ is free to download on iPhone and iPad.':
        '{n} gerakan dalam 3D, pelajaran sinar-X, peregangan berpemandu, dan satu halaman setiap hari untuk makanan, langkah, dan latihanmu. MUSQ gratis diunduh di iPhone dan iPad.',
    '{n} key exercises, right here on the web: turn the lifter, slow the rep down and see exactly which muscles do the work.':
        '{n} gerakan utama, langsung di web: putar modelnya, perlambat repetisinya, dan lihat persis otot mana yang bekerja.',
    '{n} stretches':
        '{n} peregangan',
    '{n} stretches and warm-up drills':
        '{n} peregangan dan gerakan pemanasan',
    '{n} stretches and warm-up drills on a moving 3D body, sorted by muscle: neck, shoulders, chest, back, hips, hamstrings and calves, with cues and hold times.':
        '{n} peregangan dan pemanasan pada model 3D yang bergerak, per otot: leher, bahu, dada, punggung, pinggul, hamstring, dan betis, dengan petunjuk dan durasi tahan.',
    '{s} seconds':
        '{s} detik',
    '{s} seconds each side':
        '{s} detik tiap sisi',
}
