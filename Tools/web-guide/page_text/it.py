"""Italian for page_text/en.py, and the other new sentences of the pages (UI). Exercise names stay English."""

# Lines of the app that read better with words of their own.
NAMES = {'Lunge': 'Affondo',
         'See when friends train, cheer them on and keep a streak together.': 'Scopri quando si allenano gli amici, incoraggiali e porta avanti con loro i giorni di fila.'}

LESSONS = {
    'squat': dict(
        title='Come fare lo squat: giusto e sbagliato ai raggi X | MUSQ',
        h1='Come fare lo squat',
        desc='Lo squat ai raggi X: piede tutto a terra, ginocchia in linea con le punte, bacino indietro come per sederti. E cosa succede con ginocchia in dentro o schiena curva.',
        intro='Ogni volta che ti siedi e ti rialzi fai uno squat. Il video mostra questo gesto su ossa e muscoli: a farti risalire sono i glutei e la parte anteriore delle cosce, mentre la schiena resta dritta come un bastone.',
        steps=['Mettiti in piedi davanti a una sedia, con i piedi più o meno alla larghezza delle spalle e le punte un po’ in fuori.',
               'Porta indietro il bacino e scendi fino a toccare la sedia, poi spingi via il pavimento e rialzati. Fai 2 o 3 serie da 8–10 ripetizioni.',
               'Quando il movimento ti sembra stabile, togli la sedia. Poi tieni un manubrio leggero al petto, come nel Goblet Squat.'],
        faqs=[('Le ginocchia possono andare oltre le punte dei piedi nello squat?',
               'Sì, possono. Quello che conta è che siano rivolte nella stessa direzione delle punte e che tutto il piede resti a terra. Quanto vanno in avanti dipende dalle tue gambe e dalle tue caviglie.'),
              ('Perché nello squat le ginocchia cedono verso l’interno?',
               'Spesso perché il peso è troppo alto o perché i piedi si inclinano verso l’interno. Usa un peso più leggero, tieni tutto il piede a terra e spingi le ginocchia in fuori, come se tendessi un elastico.'),
              ('Perché nello squat si alzano i talloni?',
               'Spesso la causa sono le caviglie rigide. Per ora metti i talloni su due dischi sottili e, prima dello squat, sciogli le caviglie con il Knee-to-Wall Ankle Mobilization.')]),
    'bracing': dict(
        title='Come attivare il core (bracing): lezione a raggi X | MUSQ',
        h1='Come attivare il core',
        desc='Il bracing visto da dentro: costole sopra il bacino, inspira allargando il giro vita, contrai tutto intorno ed espira piano. Giusto e sbagliato su ossa e muscoli.',
        intro='Attivare il core (in inglese bracing) tiene ferma la schiena sotto carico. Inspiri allargando tutto il giro vita, poi contrai i muscoli tutto intorno come se stessi per ricevere un pugno: così la colonna è sostenuta da ogni lato.',
        steps=['Mettiti in piedi con il busto eretto, le costole sopra il bacino e le mani attorno alla vita.',
               'Inspira in modo che le mani si spostino verso l’esterno davanti, ai lati e dietro. Poi contrai i muscoli tutto intorno alla vita, contro le mani.',
               'Espira lentamente senza perdere la contrazione. Fai cinque respiri, poi contrai allo stesso modo prima di ogni ripetizione.'],
        faqs=[('Attivare il core è come tirare dentro la pancia?',
               'No, è quasi il contrario. Tirare dentro la pancia restringe la vita e toglie sostegno alla schiena. Nel bracing il giro vita si allarga in modo uniforme, tutto intorno.'),
              ('Bisogna trattenere il respiro quando si sollevano pesi?',
               'Non serve. Mantieni il core attivo ed espira piano durante lo sforzo. Se hai la pressione alta o un problema cardiaco, o se sei in gravidanza, non trattenere mai il respiro sotto carico.'),
              ('In quali esercizi bisogna attivare il core?',
               'Ogni sollevamento pesante parte da lì: squat, stacchi, spinte e rematori. Il Plank è un modo semplice per fare pratica senza pesi.')]),
    'hip-hinge': dict(
        title='Hip hinge (cerniera d’anca): come si fa, ai raggi X | MUSQ',
        h1='Hip hinge: come fare la cerniera d’anca',
        desc='Impara l’hip hinge su uno scheletro in movimento: piegati sulle anche, porta il bacino indietro, schiena dritta e stinchi verticali. Poi aggiungi il bilanciere.',
        intro='L’hip hinge, o cerniera d’anca, è il modo di chinarsi a raccogliere qualcosa senza incurvare la schiena. Il bacino va indietro, le ginocchia restano leggermente flesse e il lavoro lo senti dietro le cosce invece che nella zona lombare.',
        steps=['Mettiti in piedi a un piccolo passo da un muro, dandogli le spalle.',
               'Porta il bacino indietro fino a toccare il muro. Tieni la schiena dritta e gli stinchi quasi verticali.',
               'Stringi i glutei per tornare in posizione eretta. Fai 2 o 3 serie da 10 e, man mano che diventa più facile, allontanati un po’ dal muro.'],
        faqs=[('Che differenza c’è tra hip hinge e squat?',
               'Nell’hip hinge il bacino va indietro e le ginocchia restano solo un po’ flesse. Nello squat le anche e le ginocchia si piegano insieme e scendi come per sederti tra i piedi.'),
              ('Fin dove si scende nell’hip hinge?',
               'Fermati quando senti tirare dietro le cosce. Se scendi di più, di solito è perché la schiena si incurva, non perché si piegano le anche.'),
              ('Come capire se la schiena si incurva?',
               'Tieni un bastone lungo la schiena, a contatto con la testa, la parte alta della schiena e il coccige. Se mentre ti pieghi si stacca da uno di questi punti, la schiena si è incurvata.')]),
    'push-forward': dict(
        title='Push-up e panca piana: la tecnica ai raggi X | MUSQ',
        h1='Spinta in avanti: push-up e panca piana',
        desc='Un solo video per piegamenti e panca piana: corpo in linea, addominali e glutei contratti, gomiti a 45–60°. E cosa succede se il bacino cede o i gomiti si aprono.',
        intro='Spingere una porta per aprirla, un piegamento sulle braccia e la panca piana sono lo stesso movimento. A spingere sono il petto, la parte anteriore delle spalle e i tricipiti, e dall’angolo dei gomiti dipende come stanno le spalle.',
        steps=['Appoggia le mani a un muro o a una panca. Più le mani sono in alto, più è facile.',
               'Forma una linea unica dalla testa ai talloni, contrai addominali e glutei e tieni i gomiti a 45–60° dal corpo.',
               'Spingi per allontanarti e, alla fine, allunga ancora un po’ le braccia. Quando riesci a fare 10 ripetizioni pulite, metti le mani più in basso.'],
        faqs=[('Che angolo devono avere i gomiti nei piegamenti e nella panca piana?',
               'Circa 45–60° dal corpo. Con i gomiti aperti a 90° si crea un conflitto alla spalla.'),
              ('Perché nei piegamenti il bacino cede?',
               'Perché addominali e glutei hanno mollato. Contraili prima di piegare le braccia. Se il bacino cede ancora, appoggia le mani su una panca finché non riesci a tenere il corpo in linea.'),
              ('Meglio imparare prima i piegamenti o la panca piana?',
               'I piegamenti. Non richiedono attrezzi e insegnano lo stesso angolo dei gomiti. La panca piana è lo stesso movimento, fatto a pancia in su.')]),
    'push-overhead': dict(
        title='Lento avanti ai raggi X: come tenere gomiti e schiena | MUSQ',
        h1='Spinta in alto: il lento avanti',
        desc='Il lento avanti visto sulle ossa: avambracci verticali, gomiti 30° in avanti, core attivo e scapole che ruotano verso l’alto alla fine della spinta.',
        intro='Mettere una scatola su uno scaffale alto è un lento avanti. Spalle e tricipiti spingono, e le scapole ruotano verso l’alto insieme alle braccia, così nella spalla non si crea nessun conflitto.',
        steps=['Tieni un manico di scopa davanti alle clavicole, con i polsi allineati sopra i gomiti.',
               'Porta i gomiti circa 30° in avanti, contrai gli addominali e spingi dritto in alto, sopra i piedi.',
               'In cima allungati verso l’alto, poi scendi lentamente. Fai 2 o 3 serie da 10 prima di passare dal bastone al bilanciere.'],
        faqs=[('Perché la schiena si inarca nel lento avanti?',
               'Di solito perché il peso è troppo alto o il core non è attivo. Usa meno peso, stringi i glutei, contrai gli addominali e solo allora spingi.'),
              ('Dove vanno tenuti i gomiti nel lento avanti?',
               'Un po’ davanti al corpo, circa 30° in avanti, con gli avambracci verticali. Se il bilanciere è davanti, i gomiti tirati dietro le spalle creano un conflitto nell’articolazione.'),
              ('Nel lento avanti bisogna alzare le spalle alla fine della spinta?',
               'Alla fine della spinta allungati verso l’alto, così le scapole ruotano in su insieme alle braccia. Non iniziare però la spinta alzando le spalle: tienile basse finché le braccia non stanno già salendo.')]),
    'pull-toward-you': dict(
        title='Rematore ai raggi X: prima le scapole, poi le braccia | MUSQ',
        h1='Tirata verso di te: il rematore',
        desc='Il rematore visto da dietro: busto eretto, prima le scapole, poi le braccia, ritorno lento. Il video mostra perché tirando solo di braccia escludi la schiena.',
        intro='Tirare una porta per chiuderla e fare un qualsiasi rematore in palestra sono lo stesso movimento. Cominciano le scapole, finiscono le braccia: è quest’ordine a far lavorare la schiena.',
        steps=['Fissa un elastico all’altezza del petto, tienilo a braccia tese e resta con il busto eretto, a sedere o in piedi.',
               'Stringi le scapole senza piegare i gomiti. Fai 8 di queste piccole tirate.',
               'Ora aggiungi le braccia: prima le scapole, poi i gomiti indietro. Al ritorno lascia scivolare lentamente in avanti le scapole.'],
        faqs=[('Perché sento il rematore nelle braccia e non nella schiena?',
               'Perché i gomiti si piegano prima che si muovano le scapole. Usa un peso più leggero e inizia ogni ripetizione dalle scapole, come se ci tenessi in mezzo una penna.'),
              ('Nel rematore posso inclinare il busto indietro?',
               'Un po’ va bene. Dondolare avanti e indietro no, perché allora il lavoro lo fa la zona lombare.'),
              ('Verso dove si tira nel rematore?',
               'Verso la pancia o le costole basse, con i gomiti che vanno dritti indietro.')]),
    'pull-down': dict(
        title='Lat machine e trazioni: la tecnica ai raggi X | MUSQ',
        h1='Tirata in basso: lat machine e trazioni',
        desc='Lat machine e trazioni: prima le scapole in basso, busto indietro di 10–30°, barra al petto alto, ritorno lento. Nel video i dorsali al lavoro e due errori comuni.',
        intro='Tirare giù una serranda, usare la lat machine e fare una trazione cominciano allo stesso modo: le scapole scendono prima che le braccia si pieghino. Poi i dorsali portano i gomiti verso le tasche posteriori.',
        steps=['Appenditi a una sbarra oppure impugna la barra della lat machine a braccia tese.',
               'Senza piegare i gomiti, allontana le spalle dalle orecchie, poi lasciale risalire. Fallo 8 volte.',
               'Poi fai la tirata completa: prima le scapole, gomiti verso le tasche posteriori, barra alla parte alta del petto.'],
        faqs=[('Conviene tirare la barra dietro la nuca?',
               'Tirala davanti, verso la parte alta del petto. Dietro la nuca le spalle finiscono in una posizione forzata e non ci guadagnano niente.'),
              ('Quanto va inclinato indietro il busto alla lat machine?',
               'Circa 10–30°, dalle anche, con la schiena dritta. Mentre la barra scende puoi inclinare il busto ancora un po’, ma non dondolare per iniziare la ripetizione.'),
              ('Non riesco ancora a fare una trazione: cosa devo allenare?',
               'Il Lat Pulldown insegna la stessa traiettoria con un carico inferiore al tuo peso corporeo. Anche lì inizia ogni ripetizione dalle scapole e aumenta il peso poco alla volta.')]),
    'lunge': dict(
        title='Affondi: piedi, ginocchia e schiena ai raggi X | MUSQ',
        h1='Come fare gli affondi',
        desc='Affondi: piedi su due binari, giù dritto come un ascensore, spinta sul tallone davanti. Guarda ai raggi X perché si traballa e dove finisce il carico.',
        intro='Fare un affondo vuol dire inginocchiarsi e rialzarsi, una gamba alla volta. Lavorano i glutei e la parte anteriore della coscia, e dalla distanza tra i piedi dipende se traballi o no.',
        steps=['Tieniti a un muro o a un rack. Porta un piede indietro e tieni i piedi alla larghezza delle anche, come su due binari.',
               'Scendi dritto finché il ginocchio dietro non è appena sopra il pavimento, con il petto aperto.',
               'Spingi con il tallone davanti per rialzarti. Fai 8 ripetizioni per lato, poi prova senza tenerti.'],
        faqs=[('Perché perdo l’equilibrio negli affondi?',
               'Probabilmente i piedi sono sulla stessa linea, come su un filo. Quando fai il passo, tienili alla larghezza delle anche.'),
              ('Gli affondi indietro caricano meno le ginocchia?',
               'Il passo indietro carica le ginocchia meno di quello in avanti, quindi è un buon affondo per cominciare.'),
              ('Quanto bisogna scendere negli affondi?',
               'Finché il ginocchio dietro non è appena sopra il pavimento. Se per ora è troppo, fermati più in alto e tieni a terra il tallone davanti.')]),
    'rotation': dict(
        title='Rotazione del busto: come farla bene, ai raggi X | MUSQ',
        h1='Come girarsi: la rotazione del busto',
        desc='Rotazione del busto: prima ti raddrizzi, poi bacino e spalle girano insieme e il tallone dietro si alza. Guarda dove va lo sforzo se il bacino è bloccato.',
        intro='Girarti per passare qualcosa a chi ti sta accanto è una rotazione. Bacino, busto e tallone dietro girano insieme, e gli addominali laterali fanno da freno.',
        steps=['Mettiti in piedi con il busto eretto, le braccia tese davanti a te e le mani unite.',
               'Ruota da un lato, bacino e spalle insieme. Lascia che il tallone dietro si alzi e giri.',
               'Torna lentamente e cambia lato. Fai 8 ripetizioni per lato, poi prova con un cavo leggero.'],
        faqs=[('Il bacino deve restare fermo durante la rotazione?',
               'Non quando ruoti in piedi con un peso: a bacino bloccato, tutto lo sforzo finisce sulla zona lombare. Le piccole rotazioni del riscaldamento, come lo Standing Trunk Rotation, sono diverse: non hanno carico e partono dalle costole.'),
              ('Perché raddrizzare il busto prima di ruotare?',
               'Ruotare con la schiena curva sotto carico comprime e torce i dischi vertebrali. Prima allungati verso l’alto, come se un filo ti alzasse la testa, poi ruota.'),
              ('Quali muscoli fanno ruotare il busto?',
               'Gli addominali laterali, cioè gli obliqui. Sono sempre loro a frenare la rotazione, quindi il ritorno deve essere lento quanto l’andata.')]),
    'carry': dict(
        title='Farmer’s walk: come portare i pesi, ai raggi X | MUSQ',
        h1='Come portare i pesi',
        desc='Farmer’s walk, o farmer’s carry: busto eretto, spalle basse, passi corti e regolari. Guarda cosa fa alla colonna una sola borsa pesante e quali muscoli ti reggono.',
        intro='Anche portare la spesa a casa è un esercizio. Con le spalle basse e il busto dritto come un palo, presa, addominali e parte alta della schiena lavorano a ogni passo.',
        steps=['Prendi un peso per mano. Prima del primo passo, raddrizza il busto e abbassa le spalle.',
               'Cammina a passi corti e regolari per 20–30 secondi, tenendo fermi i pesi.',
               'Riposa e ripeti tre volte. Più avanti, porta un solo peso da un lato e tieni il busto altrettanto eretto.'],
        faqs=[('Quanto peso usare nel farmer’s walk?',
               'Abbastanza da far faticare la presa negli ultimi passi, ma non tanto da farti perdere la posizione eretta. Se ti inclini, alzi le spalle o fai oscillare i pesi, riduci il carico.'),
              ('Che cosa allena il farmer’s walk?',
               'La presa e gli avambracci, la parte alta della schiena, gli addominali e le gambe. Con un solo peso, a lavorare di più sono gli addominali del lato opposto, che tengono dritto il busto.'),
              ('Bisogna alzare le spalle mentre si cammina?',
               'No. Se alzi le spalle e ti curvi, i primi a stancarsi sono il collo e la parte alta della schiena. Lascia scendere le spalle e tieni il petto aperto.')]),
}

ZONES = {
    'warm-up': dict(
        title='Riscaldamento dinamico: 14 esercizi prima dei pesi | MUSQ',
        h1='Esercizi di riscaldamento dinamico',
        desc='Riscaldamento dinamico in quattordici esercizi: slanci delle gambe, cerchi con le braccia, hip hinge, gatto-mucca e altri. Guardali in 3D e componi il tuo.',
        intro='Gli esercizi in movimento scaldano le articolazioni e i muscoli che stai per caricare. Scegline da quattro a sei adatti all’allenamento di oggi e dedica a ciascuno 30–60 secondi.',
        faqs=[('Quanto deve durare il riscaldamento?',
               'Per la maggior parte degli allenamenti bastano da cinque a dieci minuti: qualche esercizio in movimento, poi una o due serie leggere del primo esercizio con i pesi.'),
              ('Quali esercizi di riscaldamento fare prima dello squat?',
               'Hip Hinge, Knee-to-Wall Ankle Mobilization, Adductor Rock-Back e Lateral Leg Swings risvegliano le anche, le caviglie e l’interno coscia. Subito dopo fai una serie leggera di squat.'),
              ('Quali esercizi di riscaldamento fare prima delle spinte?',
               'Arm Circles, Wall Angels e Open Book aprono il petto e mettono in movimento le spalle. Poi fai qualche spinta con il bilanciere scarico o con manubri leggeri.')]),
    'shoulders': dict(
        title='Stretching per collo e spalle: 4 esercizi in 3D | MUSQ',
        h1='Stretching per collo e spalle',
        desc='Quattro esercizi di stretching in 3D per collo, trapezio superiore, deltoidi posteriori e cuffia dei rotatori: posizione, indicazioni, tempi e muscolo da sentire.',
        intro='Per i punti che si irrigidiscono alla scrivania e dopo l’allenamento: i lati e il retro del collo, il retro della spalla e la cuffia dei rotatori. Muoviti lentamente e usa pochissima forza sul collo.',
        faqs=[('Quanta forza bisogna usare nello stretching del collo?',
               'Quasi nessuna. Appoggia la mano sulla testa e lascia fare al suo peso. L’allungamento deve essere lieve, mai pungente e senza formicolii.'),
              ('Si può fare stretching al collo tutti i giorni?',
               'Sì, tenute delicate di 30 secondi vanno bene ogni giorno. Se il dolore dura per settimane o scende lungo un braccio, rivolgiti a un medico.'),
              ('Quando conviene fare stretching per le spalle?',
               'Dopo l’allenamento o in un giorno di riposo. Prima delle spinte scegli esercizi in movimento, come Arm Circles e Wall Angels.')]),
    'chest-arms': dict(
        title='Stretching petto, bicipiti, tricipiti e avambracci | MUSQ',
        h1='Stretching per petto e braccia',
        desc='Cinque esercizi di stretching per petto, deltoidi anteriori, bicipiti, tricipiti e avambracci, in 3D: con indicazioni, tempi e il muscolo che devi sentire.',
        intro='Dopo un giorno di spinte o di tirate, petto e braccia sono i primi a irrigidirsi. Per il petto e i bicipiti ti basta il montante di un rack. Il resto puoi farlo ovunque.',
        faqs=[('Perché nello stretching del petto sento tirare la parte anteriore della spalla?',
               'Probabilmente il gomito è troppo alto o la rotazione è eccessiva. Tieni il gomito all’altezza della spalla e ruota un po’ meno: l’allungamento si sposta nel petto.'),
              ('Come allungare gli avambracci dopo le tirate?',
               'Con il Wrist Flexor & Extensor Stretch: braccio teso, tira le dita indietro, poi piega il polso con il palmo verso di te. Fallo con entrambe le braccia.'),
              ('Conviene fare stretching al petto prima della panca piana?',
               'Non con tenute lunghe. Scaldati con Arm Circles e qualche serie leggera, e allunga il petto dopo.')]),
    'back-core': dict(
        title='Stretching schiena: dorsali, zona alta e lombare (3D) | MUSQ',
        h1='Stretching per schiena e core',
        desc='10 esercizi di stretching in 3D per dorsali, schiena alta e lombare, addome e obliqui: posizioni del bambino, del cobra e dell’ago, sospensione alla sbarra e altri.',
        intro='Dieci modi per allungare i muscoli irrigiditi da rematori, lat machine e stacchi. Comincia sul tappetino con Child’s Pose e Thread the Needle, poi usa una panca, una sbarra o il rack per i dorsali.',
        faqs=[('Quale stretching fare se la zona lombare è rigida?',
               'Double Knee-to-Chest e Child’s Pose. Entrambi incurvano dolcemente la zona lombare, senza carico. Se il dolore scende lungo una gamba o continua a tornare, fermati e rivolgiti a un medico.'),
              ('Come si allungano i dorsali?',
               'Allunga le braccia sopra la testa e porta il bacino indietro, come nel Kneeling Bench Lat Stretch e nel Racked-Bar Lat Stretch. Per un lato alla volta, usa Child’s Pose with Side Reach.'),
              ('Per quanto tempo restare in sospensione alla sbarra?',
               'Comincia con 10–20 secondi e aumenta poco alla volta. Usa un gradino per arrivare alla sbarra invece di saltare, e tieni le spalle leggermente attive.')]),
    'glutes': dict(
        title='Stretching glutei e anca: piccione, figura 4 e 90/90 | MUSQ',
        h1='Stretching per glutei e anca',
        desc='Sette esercizi di stretching per glutei ed esterno dell’anca, da sdraiati, da seduti e in piedi: piccione, figura 4, 90/90 e torsioni della colonna, in 3D.',
        intro='Dopo squat, hip thrust e lunghe giornate a sedere, i glutei si irrigidiscono. Scegli lo stretching in base allo spazio che hai: sul tappetino, su una panca o in piedi accanto a un muro.',
        faqs=[('Il Pigeon Pose mi fa male al ginocchio: con cosa lo sostituisco?',
               'Con il Figure-4 Glute Stretch, a pancia in su. Allunga gli stessi muscoli e non carica il ginocchio.'),
              ('Si può fare stretching ai glutei alla scrivania?',
               'Sì. Il Seated Figure-4 Stretch si fa su qualsiasi sedia stabile: caviglia sopra l’altra coscia, schiena dritta, busto in avanti dalle anche.'),
              ('Quante volte a settimana fare stretching per le anche?',
               'Due o tre giorni a settimana sono un buon inizio: 30 secondi per lato, da una a tre volte. Va bene anche ogni giorno, se non dà fastidio.')]),
    'hip-flexors': dict(
        title='Stretching flessori dell’anca e quadricipiti in 3D | MUSQ',
        h1='Stretching per flessori dell’anca e quadricipiti',
        desc='Stretching per flessori dell’anca e quadricipiti in 3D: con un ginocchio a terra, in piedi e con il couch stretch, più le indicazioni per non inarcare la schiena.',
        intro='Ore passate a sedere e tanti squat lasciano rigida la parte anteriore delle anche. Questi tre esercizi allungano i flessori dell’anca e i quadricipiti. Prima contrai il gluteo della gamba che stai allungando, poi spostati in avanti.',
        faqs=[('Perché sento l’allungamento nella zona lombare?',
               'Perché la schiena si inarca e l’anca non si apre. Porta il bacino in retroversione, contrai il gluteo della gamba dietro e vai un po’ meno in avanti.'),
              ('Quale dei tre è più adatto ai principianti?',
               'L’Half-Kneeling Hip Flexor Stretch. Il Couch Stretch è il più intenso dei tre, quindi lascialo per più avanti.'),
              ('Mi fa male il ginocchio quando lo appoggio a terra: cosa posso fare?',
               'Mettici sotto un cuscinetto o un asciugamano piegato, oppure passa allo Standing Quad Stretch.')]),
    'adductors': dict(
        title='Stretching interno coscia: farfalla, rana, divaricata | MUSQ',
        h1='Stretching per l’interno coscia',
        desc='Dalla farfalla, la più dolce, alla rana e allo squat profondo: sei esercizi di stretching in 3D per l’interno coscia (adduttori), con indicazioni e tempi.',
        intro='Un interno coscia più sciolto dà alle ginocchia lo spazio per seguire le punte nello squat. Comincia con il Butterfly Stretch e lo Standing Side Lunge Stretch. Quando ti sembrano facili, passa al Frog e allo Straddle.',
        faqs=[('Lo stretching dell’interno coscia aiuta nello squat?',
               'Può aiutare. Quando le ginocchia cedono verso l’interno o non riesci a scendere a fondo, una delle cause può essere un interno coscia rigido. Il Deep Squat Hold allena proprio la posizione bassa.'),
              ('Nel Butterfly Stretch bisogna spingere giù le ginocchia?',
               'No. Tieni il busto eretto e lasciale scendere da sole. Se spingi, i muscoli si contraggono e fanno resistenza.'),
              ('Come entrare gradualmente nel Frog Stretch?',
               'Parti con le ginocchia più vicine, poi porta lentamente il bacino indietro. Se il pavimento è duro, metti un asciugamano sotto le ginocchia.')]),
    'hamstrings': dict(
        title='Stretching femorali: 6 esercizi mostrati in 3D | MUSQ',
        h1='Stretching per i femorali',
        desc='Piegati sulle anche, così senti tirare le gambe e non la schiena: sei esercizi di stretching per i femorali in 3D, da sdraiati, da seduti e in piedi.',
        intro='I femorali (ischiocrurali) si allungano quando si piegano le anche, non quando si incurva la schiena. Tieni la schiena allungata in tutti e sei gli esercizi e sentirai tirare i femorali anche senza arrivare lontano con le mani.',
        faqs=[('Qual è lo stretching per i femorali più adatto a chi inizia?',
               'Il Supine Hamstring Stretch. Stai a pancia in su, una cinghia regge il piede e il pavimento mantiene piatta la schiena.'),
              ('Nello stretching dei femorali il ginocchio deve essere teso?',
               'Teso o leggermente piegato, vanno bene entrambi. Se senti tirare dietro il ginocchio e non nel muscolo, piegalo un po’.'),
              ('Perché ho sempre i femorali rigidi?',
               'A volte sono stanchi o deboli, più che corti. Fai stretching dopo l’allenamento e allenali in tutta la loro lunghezza con esercizi come il Romanian Deadlift.')]),
    'calves': dict(
        title='Stretching polpacci e tibiali: esercizi in 3D | MUSQ',
        h1='Stretching per polpacci e tibiali',
        desc='Stretching per i polpacci, al muro e sul gradino, e per i tibiali, alla panca, in 3D. Con le caviglie più sciolte scendi di più nello squat, talloni a terra.',
        intro='Nello squat i polpacci rigidi fanno staccare i talloni da terra. Due di questi esercizi allungano i polpacci, il terzo lavora sulla parte anteriore della tibia.',
        faqs=[('Nello stretching dei polpacci il ginocchio va teso o piegato?',
               'Con il ginocchio teso si allunga il muscolo grande del polpaccio, con il ginocchio piegato quello più profondo, che sta sotto. Se hai le caviglie rigide, fai il Wall Calf Stretch in tutti e due i modi.'),
              ('Ogni quanto fare stretching ai polpacci?',
               'Anche ogni giorno: 30 secondi per lato, da una a tre volte. Si sciolgono meglio a muscoli caldi.'),
              ('Lo stretching dei polpacci aiuta nello squat?',
               'Se i talloni si alzano, spesso sì. Prima dello squat aggiungi il Knee-to-Wall Ankle Mobilization.')]),
}

UI = {
    'A stretch feels tight, not sharp. If it hurts, ease off or stop.':
        'Nello stretching il muscolo deve tirare, non pungere. Se fa male, allenta o fermati.',
    'After you lift':
        'Dopo l’allenamento',
    'Are the stretches in the app free?':
        'Lo stretching nell’app è gratis?',
    'Back and core':
        'Schiena e core',
    'Basic Movement Patterns for Lifting: 10 X-Ray Lessons | MUSQ':
        'Movimenti fondamentali in palestra: 10 lezioni a raggi X | MUSQ',
    'Basic movement patterns: common questions':
        'Movimenti fondamentali: domande frequenti',
    'Before training, use drills that keep moving, such as leg swings and arm circles: they warm the joints you are about to load. Save the still holds for after, or for a rest day. A long hold right before heavy lifting can leave the muscle a little weaker for a while.':
        'Prima di allenarti scegli esercizi in movimento, come gli slanci delle gambe e i cerchi con le braccia: scaldano le articolazioni che stai per caricare. Le posizioni statiche lasciale per dopo, o per un giorno di riposo. Tenere a lungo un allungamento subito prima di sollevare carichi pesanti può lasciare il muscolo un po’ più debole per qualche tempo.',
    'Before you lift':
        'Prima dell’allenamento',
    'Calves and shins':
        'Polpacci e tibiali',
    'Chest and arms':
        'Petto e braccia',
    'Drag the lifter to turn it.':
        'Trascina il modello per ruotarlo.',
    'Easier ways into the moves. They come with MUSQ Premium and Pro.':
        'Modi più semplici per avvicinarti ai movimenti. Sono inclusi in MUSQ Premium e Pro.',
    'Exercise names stay in English.':
        'I nomi degli esercizi restano in inglese.',
    'Exercises':
        'Esercizi',
    'Exercises built on this move':
        'Esercizi basati su questo movimento',
    'Find the muscle that feels tight and watch the stretch on a moving 3D body. The orange muscle is the one you should feel.':
        'Cerca il muscolo che senti rigido e guarda l’allungamento su un corpo 3D in movimento. Il muscolo in arancione è quello che devi sentire.',
    'Footer':
        'Piè di pagina',
    'Foundations':
        'Fondamenti',
    'Foundations · free x-ray course':
        'Fondamenti · lezioni gratuite a raggi X',
    'Foundations · move {n} of {all}':
        'Fondamenti · movimento {n} di {all}',
    'Free 3D form guides':
        'Guide tecniche 3D gratis',
    'Glutes and hips':
        'Glutei e anca',
    'Good after these lifts':
        'Dopo quali esercizi farli',
    'Good before these lifts':
        'Prima di quali esercizi farli',
    'Gym Stretches and Warm-Up Drills by Muscle, in 3D | MUSQ':
        'Stretching e riscaldamento muscolo per muscolo, in 3D | MUSQ',
    'Hamstrings':
        'Femorali',
    'Hip flexors and quads':
        'Flessori dell’anca e quadricipiti',
    'How long should I hold a stretch?':
        'Per quanto tempo devo tenere un allungamento?',
    'How to practice it':
        'Come fare pratica',
    'How to stretch':
        'Come fare stretching',
    'In a squat the knees and hips bend together and you sit down between your feet. In a hip hinge the hips travel back, the knees stay soft and the shins stay close to upright. The Back Squat is the first, the Romanian Deadlift the second.':
        'Nello squat le ginocchia e le anche si piegano insieme e scendi come per sederti tra i piedi. Nell’hip hinge il bacino va indietro, le ginocchia restano leggermente flesse e gli stinchi quasi verticali. Il Back Squat è il primo dei due, il Romanian Deadlift il secondo.',
    'In the MUSQ app each lesson plays on a 3D body you can turn and zoom, and it opens the exercises built on the move. The course has {n} free lessons there.':
        'Nell’app MUSQ ogni lezione si svolge su un corpo 3D che puoi ruotare e ingrandire, e ti porta agli esercizi basati su quel movimento. Lì il corso ha {n} lezioni gratuite.',
    'In {n} languages':
        'In {n} lingue',
    'Inner thighs':
        'Interno coscia',
    'Learn the base move first':
        'Prima impara il movimento base',
    'Learn them in this order. Each has its own film, with the right form, the common mistake and a way to practice it.':
        'Imparali in quest’ordine. Ognuno ha il suo video, con l’esecuzione corretta, l’errore comune e un modo per fare pratica.',
    'MUSQ for iPhone and iPad':
        'MUSQ per iPhone e iPad',
    'MUSQ on {name}':
        'MUSQ su {name}',
    'Main':
        'Menu principale',
    'Most holds in MUSQ last 30 seconds a side. Common guidelines for adults are 10 to 30 seconds, two to four times, on two or three days a week.':
        'In MUSQ la maggior parte delle posizioni si tiene per 30 secondi per lato. Le linee guida più comuni per gli adulti indicano da 10 a 30 secondi, da due a quattro volte, due o tre giorni alla settimana.',
    'MUSQ is a free iPhone app with {n} gym exercises on a 3D lifter, x-ray lessons, stretches and a daily plan. Try {g} free 3D form guides here.':
        'MUSQ è un’app gratuita per iPhone: {n} esercizi da palestra su un modello 3D, lezioni a raggi X, stretching e piano quotidiano. Prova qui {g} guide 3D gratis.',
    'MUSQ on iPhone: {what}':
        'MUSQ su iPhone: {what}',
    'MUSQ puts {n} exercises on a 3D lifter you can turn, teaches the basic moves in x-ray, and keeps your meals, steps and workouts on one page a day. Free to download.':
        'MUSQ ti mostra {n} esercizi su un modello 3D che puoi ruotare, ti insegna i movimenti base ai raggi X e raccoglie pasti, passi e allenamenti in una sola pagina al giorno. Si scarica gratis.',
    'MUSQ reads your steps, sleep and workouts if you allow it, and never writes to Apple Health.':
        'Se glielo permetti, MUSQ legge passi, sonno e allenamenti, e non scrive mai in Apple Health.',
    'More free lessons in the app':
        'Altre lezioni gratuite nell’app',
    'More stretches by muscle':
        'Altro stretching per muscolo',
    'More than exercises':
        'Non solo esercizi',
    'Moves you make every day':
        'Movimenti che fai ogni giorno',
    'Neck and shoulders':
        'Collo e spalle',
    'Never into pain':
        'Mai fino al dolore',
    'Next move':
        'Movimento successivo',
    'Previous move':
        'Movimento precedente',
    'Pull':
        'Tirata',
    'Push':
        'Spinta',
    'Real screens from MUSQ on iPhone. Every exercise, the Foundations course, your plan and your log are free. What needs Premium or Pro says so.':
        'Schermate reali di MUSQ su iPhone. Tutti gli esercizi, il corso Fondamenti, il tuo piano e il tuo registro sono gratis. Dove serve Premium o Pro, è indicato.',
    'See all the stretches':
        'Vedi tutto lo stretching',
    'See how to do them':
        'Guarda come si fanno',
    'See the whole app':
        'Scopri tutta l’app',
    'See what’s inside':
        'Guarda cosa c’è dentro',
    'Should I stretch before or after a workout?':
        'Stretching prima o dopo l’allenamento?',
    'Show or hide the key tips':
        'Mostra o nascondi i consigli chiave',
    'Squat, bracing, hip hinge, push, pull, lunge, rotation and carry: ten short x-ray films show right and wrong form on the bones and muscles. Free from MUSQ.':
        'Squat, core attivo, hip hinge, spinta, tirata, affondo, rotazione e trasporto in dieci brevi video a raggi X: giusto e sbagliato su ossa e muscoli. Gratis con MUSQ.',
    'Squat, hip hinge, push, pull, lunge, rotation and carry, with a braced trunk under all of them. Push and pull each have two directions, forward and overhead, toward you and down, so this course counts ten moves.':
        'Squat, hip hinge (cerniera d’anca), spinta, tirata, affondo, rotazione e trasporto, con il core attivo alla base di tutti. Spinta e tirata hanno due direzioni ciascuna, in avanti e sopra la testa, verso di te e verso il basso: per questo il corso conta dieci movimenti.',
    'Start here':
        'Parti da qui',
    'Start with the squat':
        'Inizia dallo squat',
    'Start with the warm-ups':
        'Inizia dal riscaldamento',
    'Step, turn, carry':
        'Passo, rotazione, trasporto',
    'Stretch afterwards':
        'Stretching dopo l’esercizio',
    'Stretches':
        'Stretching',
    'Stretches for the muscles you train':
        'Stretching per i muscoli che alleni',
    'Stretching: common questions':
        'Stretching: domande frequenti',
    'Stuck on a move? Try a training tip':
        'Un movimento non ti riesce? Prova un consiglio di allenamento',
    'The app':
        'L’app',
    'The orange muscle is the one you should feel. A stretch feels tight, not sharp: if it hurts, ease off or stop.':
        'Il muscolo in arancione è quello che devi sentire. Deve tirare, non pungere: se fa male, allenta o fermati.',
    'The pictures show version {v}, which is on its way to the App Store.':
        'Le immagini mostrano la versione {v}, in arrivo sull’App Store.',
    'The squat, then bracing, then the hip hinge. Together they teach you to load your legs and hips while your back stays straight, and the later moves build on that.':
        'Prima lo squat, poi l’attivazione del core, poi l’hip hinge. Insieme ti insegnano a caricare le gambe e le anche tenendo la schiena dritta, e i movimenti successivi partono da lì.',
    'They come with MUSQ Pro, with a timer for each side and a 3D body you can turn. The exercises in 3D and the Foundations lessons are free.':
        'Lo stretching è incluso in MUSQ Pro, con un timer per ogni lato e un corpo 3D che puoi ruotare. Gli esercizi in 3D e le lezioni di Fondamenti sono gratis.',
    'Train with friends':
        'Allenati con gli amici',
    'Use the holds. Ease in, breathe slowly and stay for the time shown, then change sides.':
        'Scegli le posizioni statiche. Entra piano nella posizione, respira lentamente e mantienila per il tempo indicato, poi cambia lato.',
    'Use the warm-up drills. Keep moving for the whole time instead of holding the end position.':
        'Scegli gli esercizi di riscaldamento. Muoviti per tutto il tempo, senza fermarti nella posizione finale.',
    'Warm-up drills':
        'Esercizi di riscaldamento',
    'Watch it in x-ray':
        'Guardalo ai raggi X',
    'Watch the ten moves':
        'Guarda i dieci movimenti',
    'What are the basic movement patterns?':
        'Quali sono i movimenti fondamentali?',
    'What does the app add to these films?':
        'Che cosa aggiunge l’app a questi video?',
    'What is the difference between a squat and a hip hinge?':
        'Che differenza c’è tra squat e hip hinge (cerniera d’anca)?',
    'Which move should I learn first?':
        'Quale movimento conviene imparare per primo?',
    'X-ray lesson, {s} seconds, free':
        'Lezione a raggi X, {s} secondi, gratis',
    'X-ray view of the body: {name}':
        'Il corpo ai raggi X: {name}',
    'Yellow limbs show the common mistake right next to the correct form. With MUSQ Premium.':
        'Braccia e gambe in giallo mostrano l’errore comune proprio accanto all’esecuzione corretta. Con MUSQ Premium.',
    'You already make these moves: sitting down, picking up a bag, pushing a door. Learn them once and most gym lifts feel familiar. Each film shows the bones and the working muscles, right in green, wrong in amber.':
        'Questi movimenti li fai già: sederti, raccogliere una borsa, spingere una porta. Imparali una volta e la maggior parte degli esercizi in palestra ti sembrerà familiare. Ogni video mostra le ossa e i muscoli al lavoro: in verde il gesto giusto, in giallo ambra quello sbagliato.',
    'basic moves in x-ray →':
        'movimenti base ai raggi X →',
    'exercises in 3D →':
        'esercizi in 3D →',
    'exercises use these moves':
        'esercizi usano questi movimenti',
    'minutes in all':
        'minuti in tutto',
    'on a moving 3D body':
        'su un corpo 3D in movimento',
    'short films':
        'video brevi',
    'stretches and warm-ups →':
        'esercizi di stretching e riscaldamento →',
    '{name} in x-ray: right and wrong form':
        '{name} ai raggi X: esecuzione giusta e sbagliata',
    '{name} on a 3D body, stretching the {target}':
        '{name} su un corpo 3D. Allungamento: {target}',
    '{name}: common questions':
        '{name}: domande frequenti',
    '{n} drills':
        '{n} esercizi',
    '{n} exercises in 3D, x-ray lessons, guided stretches and one page a day for your meals, steps and workouts. MUSQ is free to download on iPhone and iPad.':
        '{n} esercizi in 3D, lezioni a raggi X, stretching guidato e una pagina al giorno per pasti, passi e allenamenti. MUSQ si scarica gratis su iPhone e iPad.',
    '{n} key exercises, right here on the web: turn the lifter, slow the rep down and see exactly which muscles do the work.':
        '{n} esercizi chiave, direttamente qui sul web: ruota il modello, rallenta la ripetizione e guarda esattamente quali muscoli fanno il lavoro.',
    '{n} stretches':
        '{n} esercizi di stretching',
    '{n} stretches and warm-up drills':
        '{n} esercizi di stretching e riscaldamento',
    '{n} stretches and warm-up drills on a moving 3D body, sorted by muscle: neck, shoulders, chest, back, hips, hamstrings and calves, with cues and hold times.':
        '{n} esercizi di stretching e riscaldamento su un corpo 3D animato, per muscolo: collo, spalle, petto, schiena, anca, femorali e polpacci, con indicazioni e tempi.',
    '{s} seconds':
        '{s} secondi',
    '{s} seconds each side':
        '{s} secondi per lato',
}
