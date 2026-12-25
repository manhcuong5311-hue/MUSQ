"""French for page_text/en.py, and the other new sentences of the pages (UI). Exercise names stay English."""

# Lines of the app that read better with words of their own.
NAMES = {'Lunge': 'Fente',
         'Fold at your hips': 'Penche-toi à partir des hanches',
         'Hinge at your hips, back stays straight': 'À partir des hanches, le dos reste droit',
         'Turn slowly, stop anytime': 'Tourne lentement, arrête-toi quand tu veux',
         'As if pressing the ground away': 'Comme pour l’enfoncer',
         'A slight lean is fine, no rocking': 'Tu peux te pencher un peu en arrière, sans te balancer',
         'Upright like a post': 'Buste droit comme un i'}

LESSONS = {
    'squat': dict(
        title='Comment faire un squat correctement, aux rayons X | MUSQ',
        h1='Comment faire un squat',
        desc='Le squat aux rayons X\xa0: pied à plat, genoux dans l’axe des orteils, fessiers en arrière comme pour t’asseoir, et l’effet d’un dos rond ou de genoux qui rentrent.',
        intro='Tu fais un squat chaque fois que tu t’assieds et que tu te relèves. La vidéo montre ce mouvement sur les os et les muscles\xa0: l’avant des cuisses et les fessiers te soulèvent, pendant que le dos reste droit comme un bâton.',
        steps=['Place-toi dos à une chaise, pieds écartés à peu près de la largeur des épaules, pointes un peu vers l’extérieur.',
               'Recule les fessiers jusqu’à toucher la chaise, puis repousse le sol pour te relever. Fais 2 ou 3 séries de 8 à 10 répétitions.',
               'Quand le mouvement est stable, enlève la chaise. Tiens ensuite un haltère léger devant la poitrine, comme dans un Goblet Squat.'],
        faqs=[('Mes genoux peuvent-ils dépasser les orteils pendant un squat\xa0?',
               'Oui. L’important, c’est qu’ils pointent dans la même direction que les orteils et que tout le pied reste au sol. Ils avancent plus ou moins loin selon les jambes et les chevilles de chacun.'),
              ('Pourquoi mes genoux rentrent-ils vers l’intérieur au squat\xa0?',
               'Souvent, la charge est trop lourde ou les pieds s’affaissent vers l’intérieur. Prends plus léger, garde tout le pied au sol et écarte les genoux comme pour étirer un élastique.'),
              ('Pourquoi mes talons décollent-ils du sol\xa0?',
               'Des chevilles raides en sont souvent la cause. En attendant, pose les talons sur des disques fins et assouplis les chevilles avec le Knee-to-Wall Ankle Mobilization avant tes squats.')]),
    'bracing': dict(
        title='Gainage (bracing) en musculation, vu aux rayons X | MUSQ',
        h1='Gainage (bracing)\xa0: comment serrer les abdos',
        desc='Le bon et le mauvais gainage, vus sur les os et les muscles\xa0: côtes au-dessus du bassin, inspiration tout autour de la taille, abdos serrés, expiration lente.',
        intro='Le gainage, ou bracing, garde le dos immobile sous une charge. Tu inspires en gonflant tout le tour de la taille, puis tu serres les abdos comme pour encaisser un coup de poing\xa0: la colonne est soutenue de tous les côtés.',
        steps=['Debout, buste droit, aligne les côtes au-dessus du bassin et pose les mains autour de la taille.',
               'Inspire de sorte que les mains s’écartent devant, sur les côtés et derrière. Puis serre les abdos en poussant contre les mains.',
               'Expire lentement en gardant la taille ferme. Fais cinq respirations, puis retrouve ce même gainage avant chaque répétition.'],
        faqs=[('Le gainage, est-ce la même chose que rentrer le ventre\xa0?',
               'Non, c’est presque l’inverse. Rentrer le ventre resserre la taille et prive le dos de son soutien. Avec un bon gainage, la taille pousse vers l’extérieur de façon égale, tout autour.'),
              ('Faut-il bloquer la respiration en soulevant une charge\xa0?',
               'Ce n’est pas nécessaire. Garde la taille ferme et expire lentement pendant l’effort. En cas d’hypertension, de problème cardiaque ou de grossesse, ne bloque jamais la respiration sous une charge.'),
              ('Quels exercices demandent du gainage\xa0?',
               'Tout mouvement lourd commence par là\xa0: squats, soulevés de terre, développés et rowings. Le Plank est un moyen simple de t’y exercer sans aucune charge.')]),
    'hip-hinge': dict(
        title='Charnière de hanche (hip hinge), vue aux rayons X | MUSQ',
        h1='Comment faire la charnière de hanche (hip hinge)',
        desc='Apprends la charnière de hanche sur un squelette en mouvement\xa0: plie les hanches, pousse-les vers l’arrière, dos droit, tibias verticaux. Puis ajoute une barre.',
        intro='La charnière de hanche, c’est la façon de te baisser pour ramasser un objet sans arrondir le dos. Les hanches partent vers l’arrière, les genoux restent légèrement fléchis, et tu le sens derrière les cuisses plutôt que dans le bas du dos.',
        steps=['Place-toi dos à un mur, à un petit pas de distance.',
               'Pousse les hanches vers l’arrière jusqu’à toucher le mur avec les fessiers. Garde le dos droit et les tibias presque verticaux.',
               'Serre les fessiers pour te redresser. Fais 2 ou 3 séries de 10 répétitions et éloigne-toi un peu du mur à mesure que cela devient plus facile.'],
        faqs=[('Quelle est la différence entre une charnière de hanche et un squat\xa0?',
               'Dans une charnière de hanche, les hanches partent vers l’arrière et les genoux restent seulement un peu fléchis. Dans un squat, les hanches et les genoux plient ensemble et tu descends entre les pieds.'),
              ('Jusqu’où faut-il descendre\xa0?',
               'Arrête-toi quand tu sens l’arrière des cuisses s’étirer. Si tu descends plus bas, c’est en général parce que le dos s’arrondit, et non parce que les hanches plient davantage.'),
              ('Comment savoir si mon dos s’arrondit\xa0?',
               'Tiens un bâton le long du dos, en contact avec la tête, le haut du dos et le coccyx. S’il se décolle de l’un de ces points quand tu te penches, c’est que le dos s’est arrondi.')]),
    'push-forward': dict(
        title='Pompes et développé couché\xa0: technique aux rayons X | MUSQ',
        h1='Pousser vers l’avant\xa0: les pompes et le développé couché',
        desc='Pompes et développé couché en une vidéo\xa0: corps aligné, abdos et fessiers serrés, coudes à 45–60 degrés, et l’effet d’un bassin affaissé ou de coudes écartés.',
        intro='Pousser une porte, faire une pompe ou un développé couché, c’est le même mouvement. Les pectoraux, l’avant des épaules et les triceps poussent, et c’est l’angle des coudes qui décide de ce que ressentent les épaules.',
        steps=['Pose les mains sur un mur ou un banc. Plus les mains sont hautes, plus c’est facile.',
               'Forme une ligne de la tête aux talons, serre les abdos et les fessiers, et garde les coudes entre 45 et 60 degrés du corps.',
               'Repousse l’appui et va encore un peu plus loin à la fin. Quand tu réussis 10 répétitions propres, pose les mains plus bas.'],
        faqs=[('Quel est le meilleur angle des coudes pour les pompes et le développé couché\xa0?',
               'Environ 45 à 60 degrés par rapport au corps. Des coudes complètement écartés, à 90 degrés, créent un pincement à l’épaule.'),
              ('Pourquoi mon bassin s’affaisse-t-il pendant les pompes\xa0?',
               'Les abdos et les fessiers ont lâché. Serre-les avant de plier les bras. Si le bassin s’affaisse encore, pose les mains sur un banc jusqu’à ce que tu arrives à tenir la ligne.'),
              ('Faut-il apprendre d’abord les pompes ou le développé couché\xa0?',
               'Les pompes. Elles ne demandent aucun matériel et t’apprennent le même angle des coudes. Le développé couché est le même mouvement, mais sur le dos.')]),
    'push-overhead': dict(
        title='Développé militaire aux rayons X\xa0: coudes et dos | MUSQ',
        h1='Pousser vers le haut\xa0: le développé militaire',
        desc='Le développé militaire vu sur le squelette\xa0: avant-bras verticaux, coudes à 30 degrés vers l’avant, corps gainé et omoplates qui tournent vers le haut à la fin.',
        intro='Poser une boîte en hauteur, sur une étagère, c’est déjà un développé militaire. Les épaules et les triceps poussent, et les omoplates tournent vers le haut avec les bras, ce qui évite tout pincement.',
        steps=['Tiens un manche à balai devant les clavicules, poignets au-dessus des coudes.',
               'Amène les coudes à environ 30 degrés vers l’avant, serre les abdos et pousse à la verticale, au-dessus des pieds.',
               'En haut, étire-toi vers le plafond, puis redescends lentement. Fais 2 ou 3 séries de 10 répétitions avant de remplacer le manche à balai par une barre.'],
        faqs=[('Pourquoi mon dos se cambre-t-il quand je pousse au-dessus de la tête\xa0?',
               'En général, la charge est trop lourde ou le gainage manque. Prends plus léger, serre les fessiers et les abdos, et ne pousse qu’ensuite.'),
              ('Où placer les coudes\xa0?',
               'Un peu devant le corps, à environ 30 degrés vers l’avant, avec les avant-bras verticaux. Dans un développé devant, des coudes tirés derrière les épaules créent un pincement dans l’articulation.'),
              ('Faut-il hausser les épaules en haut\xa0?',
               'En haut, étire-toi vers le plafond pour que les omoplates tournent vers le haut avec les bras. Mais ne commence pas la poussée en haussant les épaules\xa0: garde-les basses jusqu’à ce que les bras montent.')]),
    'pull-toward-you': dict(
        title='Rowing\xa0: la technique aux rayons X, omoplates d’abord | MUSQ',
        h1='Tirer vers toi\xa0: le rowing',
        desc='Le rowing vu de dos\xa0: buste droit, d’abord les omoplates, puis les bras, et un retour lent. En vidéo\xa0: pourquoi le dos ne travaille pas si les bras tirent seuls.',
        intro='Tirer une porte pour la fermer et faire n’importe quel rowing à la salle, c’est le même mouvement. Les omoplates le commencent, les bras le terminent. C’est cet ordre qui met le dos au travail.',
        steps=['Fixe un élastique à hauteur de poitrine, tiens-le bras tendus et garde le buste droit, en position assise ou debout.',
               'Serre les omoplates sans plier les coudes. Fais 8 de ces petits tirages.',
               'Ajoute maintenant les bras\xa0: d’abord les omoplates, puis les coudes vers l’arrière. Au retour, laisse les omoplates glisser lentement vers l’avant.'],
        faqs=[('Pourquoi je sens le rowing dans les bras et pas dans le dos\xa0?',
               'Les coudes plient avant que les omoplates bougent. Prends plus léger et commence chaque répétition par les omoplates, comme pour coincer un stylo entre elles.'),
              ('Puis-je me pencher en arrière pendant un rowing\xa0?',
               'Un peu, oui. Te balancer d’avant en arrière, non\xa0: c’est alors le bas du dos qui fait le travail.'),
              ('Vers où faut-il tirer\xa0?',
               'Vers le ventre ou le bas des côtes, avec les coudes qui partent droit vers l’arrière.')]),
    'pull-down': dict(
        title='Tirage vertical et tractions\xa0: technique aux rayons X | MUSQ',
        h1='Tirer vers le bas\xa0: le tirage vertical et les tractions',
        desc='Tirage vertical\xa0: omoplates basses d’abord, buste 10–30° en arrière, barre en haut de la poitrine, retour lent. En vidéo\xa0: les dorsaux et deux erreurs fréquentes.',
        intro='Tirer un volet vers le bas, faire un tirage vertical ou une traction\xa0: tout commence de la même façon. Les omoplates s’abaissent avant que les bras plient, puis les dorsaux amènent les coudes vers les poches arrière.',
        steps=['Suspends-toi à une barre, ou tiens la barre d’une machine de tirage vertical, bras tendus.',
               'Sans plier les coudes, éloigne les épaules des oreilles, puis laisse-les remonter. Fais-le 8 fois.',
               'Tire ensuite jusqu’au bout\xa0: d’abord les omoplates, puis les coudes vers les poches arrière, barre en haut de la poitrine.'],
        faqs=[('Faut-il tirer la barre derrière la nuque\xa0?',
               'Tire-la vers le haut de la poitrine, devant toi. Derrière la nuque, les épaules se retrouvent dans une position contraignante et n’y gagnent rien.'),
              ('De combien pencher le buste en arrière au tirage vertical\xa0?',
               'D’environ 10 à 30 degrés, à partir des hanches, le dos droit. Tu peux pencher le buste un peu plus pendant que la barre descend, mais ne te balance pas pour lancer la répétition.'),
              ('Je n’arrive pas encore à faire une traction. Que travailler\xa0?',
               'Le Lat Pulldown t’apprend la même trajectoire avec une charge plus légère que le poids du corps. Là aussi, commence chaque répétition par les omoplates, et ajoute du poids petit à petit.')]),
    'lunge': dict(
        title='Comment faire des fentes correctement, aux rayons X | MUSQ',
        h1='Comment faire une fente',
        desc='La fente\xa0: pieds sur deux rails, descente droite comme un ascenseur, poussée dans le talon avant. Les rayons X montrent pourquoi tu vacilles et où va la charge.',
        intro='Une fente, c’est s’agenouiller puis se relever, une jambe à la fois. Les fessiers et la cuisse avant font le travail, et c’est l’écart entre les pieds qui détermine si tu vacilles ou non.',
        steps=['Tiens-toi à un mur ou à un rack. Recule un pied en gardant les pieds écartés de la largeur des hanches, comme sur deux rails.',
               'Descends à la verticale jusqu’à ce que le genou arrière soit juste au-dessus du sol, buste droit.',
               'Pousse dans le talon avant pour te relever. Fais 8 répétitions de chaque côté, puis essaie sans te tenir.'],
        faqs=[('Pourquoi je perds l’équilibre pendant les fentes\xa0?',
               'Les pieds sont sans doute sur une seule ligne, comme sur un fil. Garde-les écartés de la largeur des hanches quand tu fais le pas.'),
              ('Les fentes arrière sont-elles plus douces pour les genoux\xa0?',
               'Un pas en arrière est plus doux pour les genoux qu’un pas en avant\xa0: c’est donc une bonne fente pour débuter.'),
              ('Jusqu’où descendre dans une fente\xa0?',
               'Jusqu’à ce que le genou arrière soit juste au-dessus du sol. Si c’est trop bas pour l’instant, arrête-toi plus haut et garde le talon avant au sol.')]),
    'rotation': dict(
        title='Rotation du tronc\xa0: la bonne technique aux rayons X | MUSQ',
        h1='Comment faire une rotation du tronc',
        desc='Rotation du tronc\xa0: redresse le buste, puis tourne le bassin et les épaules ensemble, talon arrière levé. La vidéo montre où va l’effort si le bassin est bloqué.',
        intro='Te tourner pour passer un objet à la personne d’à côté, c’est une rotation. Le bassin, le tronc et le talon arrière tournent ensemble, et les abdos des côtés, les obliques, font office de frein.',
        steps=['Debout, buste droit, tends les bras devant toi, mains jointes.',
               'Tourne d’un côté, bassin et épaules ensemble. Laisse le talon arrière se lever et pivoter.',
               'Reviens lentement et change de côté. Fais 8 répétitions de chaque côté, puis essaie à la poulie avec une charge légère.'],
        faqs=[('Le bassin doit-il rester immobile quand je tourne\xa0?',
               'Pas dans une rotation debout avec une charge\xa0: si le bassin est bloqué, c’est le bas du dos qui encaisse tout l’effort. Les petites rotations d’échauffement, comme le Standing Trunk Rotation, sont différentes\xa0: elles se font sans charge et partent des côtes.'),
              ('Pourquoi redresser d’abord le buste\xa0?',
               'Tourner avec le dos rond, sous une charge, comprime et tord les disques. Redresse d’abord le buste, comme si un fil soulevait la tête, puis tourne.'),
              ('Quels muscles font tourner le tronc\xa0?',
               'Les abdos des côtés, appelés obliques. Ils freinent aussi la rotation\xa0: le retour doit donc être aussi lent que l’aller.')]),
    'carry': dict(
        title='Marche du fermier (farmer walk), vue aux rayons X | MUSQ',
        h1='Comment porter des charges',
        desc='Marche du fermier\xa0: buste droit, épaules basses, petits pas réguliers. Regarde ce qu’un seul sac lourd fait à la colonne et quels muscles tiennent le corps droit.',
        intro='Rapporter les courses à la maison, c’est aussi un exercice. Avec les épaules basses et le corps droit comme un i, la poigne, les abdos et le haut du dos travaillent à chaque pas.',
        steps=['Prends un poids dans chaque main. Avant le premier pas, redresse le buste et abaisse les épaules.',
               'Marche à petits pas réguliers pendant 20 à 30 secondes, en gardant les poids immobiles.',
               'Repose-toi et répète trois fois. Plus tard, porte un seul poids, d’un seul côté, en gardant le buste tout aussi droit.'],
        faqs=[('Quel poids prendre pour la marche du fermier\xa0?',
               'Assez lourd pour que la prise soit difficile à tenir sur les derniers pas, assez léger pour que le buste reste droit. Si tu te penches, si tu hausses les épaules ou si les poids se balancent, prends moins lourd.'),
              ('Que fait travailler la marche du fermier\xa0?',
               'La poigne et les avant-bras, le haut du dos, les abdos et les jambes. Avec un seul poids, ce sont les abdos du côté opposé qui travaillent le plus pour garder le buste droit.'),
              ('Faut-il hausser les épaules\xa0?',
               'Non. Avec les épaules haussées et le dos rond, la nuque et le haut du dos fatiguent en premier. Laisse descendre les épaules et garde la poitrine ouverte.')]),
}

ZONES = {
    'warm-up': dict(
        title='Échauffement musculation\xa0: 14 exercices dynamiques | MUSQ',
        h1='Exercices d’échauffement dynamique',
        desc='Quatorze exercices en mouvement\xa0: balancements de jambes, cercles de bras, charnière de hanche, chat-vache… Regarde-les en 3D et compose ton échauffement.',
        intro='Les exercices en mouvement échauffent les articulations et les muscles que tu vas charger. Choisis-en quatre à six selon ta séance du jour et consacre 30 à 60 secondes à chacun.',
        faqs=[('Combien de temps doit durer un échauffement\xa0?',
               'Cinq à dix minutes suffisent pour la plupart des séances\xa0: quelques exercices en mouvement, puis une ou deux séries légères de ton premier exercice.'),
              ('Quels exercices d’échauffement faire avant les squats\xa0?',
               'Hip Hinge, Knee-to-Wall Ankle Mobilization, Adductor Rock-Back et Lateral Leg Swings réveillent les hanches, les chevilles et l’intérieur des cuisses. Enchaîne avec une série légère de squats.'),
              ('Quels exercices d’échauffement faire avant un développé\xa0?',
               'Arm Circles, Wall Angels et Open Book ouvrent la poitrine et mettent les épaules en mouvement. Pousse ensuite une barre à vide ou des haltères légers.')]),
    'shoulders': dict(
        title='Étirements du cou, des trapèzes et des épaules en 3D | MUSQ',
        h1='Étirements du cou et des épaules',
        desc='Quatre étirements pour le cou, les trapèzes supérieurs, l’arrière des épaules et la coiffe des rotateurs, en 3D\xa0: position, consignes, durée et muscle à sentir.',
        intro='Pour les zones qui se raidissent au bureau et après l’entraînement\xa0: le côté et l’arrière du cou, l’arrière de l’épaule et la coiffe des rotateurs. Bouge lentement et, pour le cou, n’utilise que très peu de force.',
        faqs=[('Faut-il tirer fort pour étirer le cou\xa0?',
               'Non, à peine. Pose la main sur la tête et laisse son poids faire le travail. Tu dois sentir une tension légère, jamais de douleur vive ni de fourmillements.'),
              ('Puis-je m’étirer le cou tous les jours\xa0?',
               'Oui, des étirements doux tenus 30 secondes conviennent tous les jours. Si la douleur dure des semaines ou descend dans un bras, consulte un médecin.'),
              ('Quand étirer les épaules\xa0?',
               'Après l’entraînement ou un jour de repos. Avant un développé, choisis des exercices en mouvement, comme les Arm Circles et les Wall Angels.')]),
    'chest-arms': dict(
        title='Étirer les pectoraux, biceps, triceps et avant-bras | MUSQ',
        h1='Étirements des pectoraux et des bras',
        desc='Cinq étirements en 3D pour les pectoraux, l’avant des épaules, les biceps, les triceps et les avant-bras, avec les consignes, la durée et le muscle à sentir.',
        intro='Après une séance de poussée ou de tirage, c’est dans les pectoraux et les bras que la raideur se sent en premier. Un montant de rack suffit pour les pectoraux et les biceps. Le reste se fait n’importe où.',
        faqs=[('Pourquoi je sens l’étirement des pectoraux à l’avant de l’épaule\xa0?',
               'Le coude est sans doute trop haut, ou tu as trop tourné. Garde le coude à hauteur d’épaule et tourne un peu moins\xa0: l’étirement passe alors dans les pectoraux.'),
              ('Comment étirer les avant-bras après une séance de tirage\xa0?',
               'Avec le Wrist Flexor & Extensor Stretch\xa0: bras tendu, tire les doigts vers l’arrière, puis fléchis le poignet, paume vers toi. Fais les deux bras.'),
              ('Faut-il étirer les pectoraux avant le développé couché\xa0?',
               'Pas avec de longs étirements statiques. Échauffe-toi avec les Arm Circles et quelques séries légères, et étire les pectoraux après.')]),
    'back-core': dict(
        title='Étirements du dos\xa0: dorsaux, lombaires, haut du dos | MUSQ',
        h1='Étirements du dos et des abdos',
        desc='Dix étirements en 3D pour les dorsaux, le haut et le bas du dos, les abdos et les obliques\xa0: posture de l’enfant, cobra, Thread the Needle, suspension à la barre…',
        intro='Dix façons d’allonger les muscles que les rowings, les tirages et les soulevés de terre raidissent. Commence sur le tapis avec Child’s Pose et Thread the Needle, puis utilise un banc, une barre ou le rack pour les dorsaux.',
        faqs=[('Quel étirement faire quand le bas du dos est raide\xa0?',
               'Double Knee-to-Chest et Child’s Pose. Les deux laissent le bas du dos s’arrondir en douceur, sans aucune charge. Si la douleur descend dans une jambe ou revient sans cesse, arrête et consulte un médecin.'),
              ('Comment étirer les dorsaux\xa0?',
               'Tends les bras au-dessus de la tête et recule les fessiers, comme dans le Kneeling Bench Lat Stretch et le Racked-Bar Lat Stretch. Pour un côté à la fois, choisis Child’s Pose with Side Reach.'),
              ('Combien de temps rester en suspension à une barre\xa0?',
               'Commence par 10 à 20 secondes et allonge la durée petit à petit. Monte sur une marche pour saisir la barre au lieu de sauter, et garde les épaules légèrement engagées.')]),
    'glutes': dict(
        title='Étirements des fessiers\xa0: pigeon, figure 4 et 90/90 | MUSQ',
        h1='Étirements des fessiers et des hanches',
        desc='Sept étirements des fessiers et des côtés des hanches, en position allongée, assise ou debout\xa0: pigeon, figure 4, 90/90 et torsions, sur un corps 3D.',
        intro='Les fessiers se raidissent après les squats, les hip thrusts et les longues journées en position assise. Choisis l’étirement selon la place que tu as\xa0: sur un tapis, sur un banc ou debout près d’un mur.',
        faqs=[('Le Pigeon Pose me fait mal au genou. Que faire à la place\xa0?',
               'Le Figure-4 Glute Stretch, sur le dos. Il étire les mêmes muscles sans mettre de poids sur le genou.'),
              ('Puis-je étirer les fessiers au bureau\xa0?',
               'Oui. Le Seated Figure-4 Stretch se fait sur n’importe quelle chaise ferme\xa0: pose la cheville sur l’autre cuisse, garde le dos droit et penche le buste vers l’avant à partir des hanches.'),
              ('À quelle fréquence étirer les hanches\xa0?',
               'Deux ou trois jours par semaine, c’est un bon début\xa0: 30 secondes de chaque côté, une à trois fois. Tous les jours, c’est possible aussi, si cela reste confortable.')]),
    'hip-flexors': dict(
        title='Étirements du psoas et des quadriceps, montrés en 3D | MUSQ',
        h1='Étirements des fléchisseurs de hanche et des quadriceps',
        desc='Étirer le psoas et les quadriceps\xa0: un genou au sol, debout ou avec le Couch Stretch, sur un corps 3D, avec les consignes pour ne pas cambrer le dos.',
        intro='Des heures en position assise et beaucoup de squats raidissent l’avant des hanches. Ces trois étirements allongent les fléchisseurs de la hanche (psoas) et les quadriceps. Serre d’abord le fessier de la jambe que tu étires, puis avance.',
        faqs=[('Pourquoi je sens l’étirement dans le bas du dos\xa0?',
               'Le dos se cambre au lieu de laisser la hanche s’ouvrir. Rentre le bassin, serre le fessier de la jambe arrière et avance un peu moins.'),
              ('Quel étirement choisir pour débuter\xa0?',
               'Le Half-Kneeling Hip Flexor Stretch. Le Couch Stretch est le plus intense des trois\xa0: garde-le pour plus tard.'),
              ('J’ai mal au genou quand je m’agenouille. Que faire\xa0?',
               'Glisse un coussin ou une serviette pliée dessous, ou fais plutôt le Standing Quad Stretch.')]),
    'adductors': dict(
        title='Étirements des adducteurs\xa0: papillon et grenouille | MUSQ',
        h1='Étirements des adducteurs (intérieur des cuisses)',
        desc='Six étirements des adducteurs, du papillon tout en douceur à la grenouille et au squat profond tenu, sur un corps 3D en mouvement, avec consignes et durées.',
        intro='Des adducteurs plus souples laissent aux genoux la place de suivre les orteils pendant un squat. Commence par le Butterfly Stretch et le Standing Side Lunge Stretch. Passe au Frog et au Straddle quand les premiers deviennent faciles.',
        faqs=[('Étirer les adducteurs améliore-t-il le squat\xa0?',
               'C’est possible. Si les genoux rentrent vers l’intérieur ou si tu n’arrives pas à descendre bas, des adducteurs raides sont peut-être l’une des raisons. Le Deep Squat Hold, lui, travaille directement la position basse.'),
              ('Faut-il appuyer sur les genoux dans le Butterfly Stretch\xa0?',
               'Non. Garde le buste droit et laisse-les tomber d’eux-mêmes. Quand tu appuies, les muscles se contractent pour résister.'),
              ('Comment entrer en douceur dans le Frog Stretch\xa0?',
               'Commence avec les genoux plus rapprochés, puis recule lentement les fessiers. Sur un sol dur, glisse une serviette sous les genoux.')]),
    'hamstrings': dict(
        title='Étirements des ischio-jambiers\xa0: 6 exercices en 3D | MUSQ',
        h1='Étirements des ischio-jambiers',
        desc='Six étirements des ischio-jambiers en 3D, en position allongée, assise ou debout. Plie les hanches pour sentir l’étirement dans les jambes et non dans le dos.',
        intro='Les ischio-jambiers s’étirent quand les hanches plient, pas quand le dos s’arrondit. Garde le dos droit dans les six étirements et tu les sentiras sans chercher à aller loin.',
        faqs=[('Quel étirement des ischio-jambiers choisir pour débuter\xa0?',
               'Le Supine Hamstring Stretch. Il se fait sur le dos, une sangle tient le pied, et le sol garde le dos à plat.'),
              ('Le genou doit-il être tendu\xa0?',
               'Tendu ou légèrement fléchi, les deux conviennent. Si tu sens que ça tire derrière le genou et non dans le muscle, plie-le un peu.'),
              ('Pourquoi mes ischio-jambiers sont-ils toujours raides\xa0?',
               'Parfois, ils sont fatigués ou faibles plutôt que trop courts. Étire-les après l’entraînement et renforce-les sur toute leur longueur avec des exercices comme le Romanian Deadlift.')]),
    'calves': dict(
        title='Étirer les mollets et les tibias\xa0: 3 exercices en 3D | MUSQ',
        h1='Étirements des mollets et des tibias',
        desc='Trois étirements en 3D\xa0: les mollets au mur ou sur une marche, les tibias au banc. Des chevilles plus souples, c’est un squat plus bas, talons au sol.',
        intro='Des mollets raides font décoller les talons du sol pendant un squat. Deux de ces étirements allongent les mollets, le troisième agit sur l’avant du tibia.',
        faqs=[('Genou tendu ou plié pour étirer les mollets\xa0?',
               'Le genou tendu étire le gros muscle du mollet\xa0; le genou plié, le muscle plus profond situé dessous. Fais le Wall Calf Stretch des deux façons si tu as les chevilles raides.'),
              ('À quelle fréquence étirer les mollets\xa0?',
               'Tous les jours, sans problème\xa0: 30 secondes de chaque côté, une à trois fois. Ils s’assouplissent mieux quand le corps est chaud.'),
              ('Étirer les mollets améliore-t-il le squat\xa0?',
               'Souvent, oui, si les talons décollent. Avant tes squats, ajoute le Knee-to-Wall Ankle Mobilization.')]),
}

UI = {
    'A stretch feels tight, not sharp. If it hurts, ease off or stop.':
        'Un étirement, c’est une tension, pas une douleur vive. Si ça fait mal, relâche un peu ou arrête.',
    'After you lift':
        'Après la séance',
    'Are the stretches in the app free?':
        'Les étirements de l’app sont-ils gratuits\xa0?',
    'Back and core':
        'Dos et abdos',
    'Basic Movement Patterns for Lifting: 10 X-Ray Lessons | MUSQ':
        '10 mouvements de base en musculation, aux rayons X | MUSQ',
    'Basic movement patterns: common questions':
        'Mouvements de base\xa0: questions fréquentes',
    'Before training, use drills that keep moving, such as leg swings and arm circles: they warm the joints you are about to load. Save the still holds for after, or for a rest day. A long hold right before heavy lifting can leave the muscle a little weaker for a while.':
        'Avant l’entraînement, choisis des exercices en mouvement, comme les balancements de jambes et les cercles de bras\xa0: ils échauffent les articulations que tu vas charger. Garde les étirements statiques pour après, ou pour un jour de repos. Tenir longtemps un étirement juste avant de soulever lourd peut affaiblir un peu le muscle pendant un moment.',
    'Before you lift':
        'Avant la séance',
    'Calves and shins':
        'Mollets et tibias',
    'Chest and arms':
        'Pectoraux et bras',
    'Drag the lifter to turn it.':
        'Fais glisser l’athlète pour le faire tourner.',
    'Easier ways into the moves. They come with MUSQ Premium and Pro.':
        'Des façons plus faciles d’aborder les mouvements. Elles sont incluses dans MUSQ Premium et Pro.',
    'Exercise names stay in English.':
        'Les noms des exercices restent en anglais.',
    'Exercises':
        'Exercices',
    'Exercises built on this move':
        'Exercices basés sur ce mouvement',
    'Find the muscle that feels tight and watch the stretch on a moving 3D body. The orange muscle is the one you should feel.':
        'Trouve le muscle qui te paraît raide et regarde l’étirement sur un corps 3D en mouvement. Le muscle en orange est celui que tu dois sentir.',
    'Footer':
        'Pied de page',
    'Foundations':
        'Fondamentaux',
    'Foundations · free x-ray course':
        'Fondamentaux · cours gratuit aux rayons X',
    'Foundations · move {n} of {all}':
        'Fondamentaux · mouvement {n} sur {all}',
    'Free 3D form guides':
        'Guides d’exécution 3D gratuits',
    'Glutes and hips':
        'Fessiers et hanches',
    'Good after these lifts':
        'À faire après ces exercices',
    'Good before these lifts':
        'À faire avant ces exercices',
    'Gym Stretches and Warm-Up Drills by Muscle, in 3D | MUSQ':
        'Étirements et échauffements par muscle, en 3D | MUSQ',
    'Hamstrings':
        'Ischio-jambiers',
    'Hip flexors and quads':
        'Fléchisseurs de hanche et quadriceps',
    'How long should I hold a stretch?':
        'Combien de temps tenir un étirement\xa0?',
    'How to practice it':
        'Comment travailler ce mouvement',
    'How to stretch':
        'Comment s’étirer',
    'In a squat the knees and hips bend together and you sit down between your feet. In a hip hinge the hips travel back, the knees stay soft and the shins stay close to upright. The Back Squat is the first, the Romanian Deadlift the second.':
        'Dans un squat, les genoux et les hanches fléchissent ensemble et tu descends entre les pieds. Dans une charnière de hanche, les hanches partent vers l’arrière, les genoux restent légèrement fléchis et les tibias presque verticaux. Le Back Squat est du premier type, le Romanian Deadlift du second.',
    'In the MUSQ app each lesson plays on a 3D body you can turn and zoom, and it opens the exercises built on the move. The course has {n} free lessons there.':
        'Dans l’app MUSQ, chaque leçon est animée sur un corps 3D que tu peux faire tourner et agrandir, et elle mène aux exercices basés sur ce mouvement. Le cours y compte {n} leçons gratuites.',
    'In {n} languages':
        'En {n} langues',
    'Inner thighs':
        'Adducteurs',
    'Learn the base move first':
        'Apprends d’abord le mouvement de base',
    'Learn them in this order. Each has its own film, with the right form, the common mistake and a way to practice it.':
        'Apprends-les dans cet ordre. Chacun a sa vidéo, avec la bonne exécution, l’erreur fréquente et une façon de t’exercer.',
    'MUSQ for iPhone and iPad':
        'MUSQ pour iPhone et iPad',
    'MUSQ on {name}':
        'MUSQ sur {name}',
    'Main':
        'Menu principal',
    'Most holds in MUSQ last 30 seconds a side. Common guidelines for adults are 10 to 30 seconds, two to four times, on two or three days a week.':
        'La plupart des étirements statiques de MUSQ se tiennent 30 secondes de chaque côté. Pour les adultes, les recommandations courantes sont de 10 à 30 secondes, deux à quatre fois, deux ou trois jours par semaine.',
    'MUSQ is a free iPhone app with {n} gym exercises on a 3D lifter, x-ray lessons, stretches and a daily plan. Try {g} free 3D form guides here.':
        'MUSQ, l’app iPhone gratuite\xa0: {n} exercices de musculation sur un athlète 3D, leçons aux rayons X, étirements et plan du jour. Essaie ici {g} guides 3D gratuits.',
    'MUSQ on iPhone: {what}':
        'MUSQ sur iPhone\xa0: {what}',
    'MUSQ puts {n} exercises on a 3D lifter you can turn, teaches the basic moves in x-ray, and keeps your meals, steps and workouts on one page a day. Free to download.':
        'MUSQ te montre {n} exercices sur un athlète 3D que tu fais tourner, t’apprend les mouvements de base aux rayons X et réunit tes repas, tes pas et tes séances sur une page par jour. Téléchargement gratuit.',
    'MUSQ reads your steps, sleep and workouts if you allow it, and never writes to Apple Health.':
        'MUSQ lit tes pas, ton sommeil et tes séances si tu l’autorises, et n’écrit jamais dans Apple Health.',
    'More free lessons in the app':
        'D’autres leçons gratuites dans l’app',
    'More stretches by muscle':
        'Autres étirements par muscle',
    'More than exercises':
        'Plus que des exercices',
    'Moves you make every day':
        'Des mouvements que tu fais tous les jours',
    'Neck and shoulders':
        'Cou et épaules',
    'Never into pain':
        'Jamais jusqu’à la douleur',
    'Next move':
        'Mouvement suivant',
    'Previous move':
        'Mouvement précédent',
    'Pull':
        'Tirer',
    'Push':
        'Pousser',
    'Real screens from MUSQ on iPhone. Every exercise, the Foundations course, your plan and your log are free. What needs Premium or Pro says so.':
        'De vrais écrans de MUSQ sur iPhone. Tous les exercices, le cours Fondamentaux, ton plan et ton journal sont gratuits. Quand il faut Premium ou Pro, c’est indiqué.',
    'See all the stretches':
        'Voir tous les étirements',
    'See how to do them':
        'Voir comment les faire',
    'See the whole app':
        'Voir toute l’app',
    'See what’s inside':
        'Découvrir l’app',
    'Should I stretch before or after a workout?':
        'Faut-il s’étirer avant ou après l’entraînement\xa0?',
    'Show or hide the key tips':
        'Afficher ou masquer les conseils clés',
    'Squat, bracing, hip hinge, push, pull, lunge, rotation and carry: ten short x-ray films show right and wrong form on the bones and muscles. Free from MUSQ.':
        'Squat, gainage, charnière de hanche, poussée, tirage, fente, rotation, port de charge\xa0: dix courtes vidéos gratuites aux rayons X, bonne et mauvaise exécution.',
    'Squat, hip hinge, push, pull, lunge, rotation and carry, with a braced trunk under all of them. Push and pull each have two directions, forward and overhead, toward you and down, so this course counts ten moves.':
        'Le squat, la charnière de hanche, la poussée, le tirage, la fente, la rotation et le port de charge, tous avec un tronc gainé. La poussée et le tirage ont chacun deux directions, vers l’avant et vers le haut, vers toi et vers le bas\xa0: ce cours compte donc dix mouvements.',
    'Start here':
        'Commence ici',
    'Start with the squat':
        'Commencer par le squat',
    'Start with the warm-ups':
        'Commencer par l’échauffement',
    'Step, turn, carry':
        'Faire un pas, tourner, porter',
    'Stretch afterwards':
        'Étire-toi ensuite',
    'Stretches':
        'Étirements',
    'Stretches for the muscles you train':
        'Des étirements pour les muscles que tu travailles',
    'Stretching: common questions':
        'Étirements\xa0: questions fréquentes',
    'Stuck on a move? Try a training tip':
        'Un mouvement te résiste\xa0? Regarde les conseils d’entraînement',
    'The app':
        'L’app',
    'The orange muscle is the one you should feel. A stretch feels tight, not sharp: if it hurts, ease off or stop.':
        'Le muscle en orange est celui que tu dois sentir. Un étirement, c’est une tension, pas une douleur vive\xa0: si ça fait mal, relâche un peu ou arrête.',
    'The pictures show version {v}, which is on its way to the App Store.':
        'Les images montrent la version {v}, bientôt disponible sur l’App Store.',
    'The squat, then bracing, then the hip hinge. Together they teach you to load your legs and hips while your back stays straight, and the later moves build on that.':
        'Le squat, puis le gainage, puis la charnière de hanche. Ensemble, ils t’apprennent à charger les jambes et les hanches en gardant le dos droit, et les mouvements suivants partent de là.',
    'They come with MUSQ Pro, with a timer for each side and a 3D body you can turn. The exercises in 3D and the Foundations lessons are free.':
        'Ils sont inclus dans MUSQ Pro, avec un minuteur pour chaque côté et un corps 3D que tu peux faire tourner. Les exercices en 3D et les leçons du cours Fondamentaux, eux, sont gratuits.',
    'Train with friends':
        'Entraîne-toi avec tes amis',
    'Use the holds. Ease in, breathe slowly and stay for the time shown, then change sides.':
        'Choisis les étirements statiques. Entre doucement dans la position, respire lentement et tiens le temps indiqué, puis change de côté.',
    'Use the warm-up drills. Keep moving for the whole time instead of holding the end position.':
        'Choisis les exercices d’échauffement. Reste en mouvement pendant toute la durée au lieu de tenir la position finale.',
    'Warm-up drills':
        'Échauffement',
    'Watch it in x-ray':
        'Voir aux rayons X',
    'Watch the ten moves':
        'Voir les dix mouvements',
    'What are the basic movement patterns?':
        'Quels sont les mouvements de base en musculation\xa0?',
    'What does the app add to these films?':
        'Qu’est-ce que l’app apporte en plus de ces vidéos\xa0?',
    'What is the difference between a squat and a hip hinge?':
        'Quelle est la différence entre un squat et une charnière de hanche (hip hinge)\xa0?',
    'Which move should I learn first?':
        'Quel mouvement apprendre en premier\xa0?',
    'X-ray lesson, {s} seconds, free':
        'Leçon aux rayons X, {s} secondes, gratuite',
    'X-ray view of the body: {name}':
        'Le corps aux rayons X\xa0: {name}',
    'Yellow limbs show the common mistake right next to the correct form. With MUSQ Premium.':
        'Des bras et des jambes en jaune montrent l’erreur fréquente juste à côté de la bonne exécution. Avec MUSQ Premium.',
    'You already make these moves: sitting down, picking up a bag, pushing a door. Learn them once and most gym lifts feel familiar. Each film shows the bones and the working muscles, right in green, wrong in amber.':
        'Ces mouvements, tu les fais déjà\xa0: t’asseoir, ramasser un sac, pousser une porte. Apprends-les une fois et la plupart des exercices de la salle te sembleront familiers. Chaque vidéo montre les os et les muscles au travail, le bon geste en vert, le mauvais en ambre.',
    'basic moves in x-ray →':
        'mouvements de base aux rayons X →',
    'exercises in 3D →':
        'exercices en 3D →',
    'exercises use these moves':
        'exercices utilisent ces mouvements',
    'minutes in all':
        'minutes en tout',
    'on a moving 3D body':
        'sur un corps 3D en mouvement',
    'short films':
        'vidéos courtes',
    'stretches and warm-ups →':
        'étirements et échauffements →',
    '{name} in x-ray: right and wrong form':
        '{name} aux rayons X\xa0: bonne et mauvaise exécution',
    '{name} on a 3D body, stretching the {target}':
        '{name} sur un corps 3D, zone étirée\xa0: {target}',
    '{name}: common questions':
        '{name}\xa0: questions fréquentes',
    '{n} drills':
        '{n} exercices',
    '{n} exercises in 3D, x-ray lessons, guided stretches and one page a day for your meals, steps and workouts. MUSQ is free to download on iPhone and iPad.':
        '{n} exercices en 3D, des leçons aux rayons X, des étirements guidés et une page par jour pour tes repas, tes pas et tes séances. MUSQ se télécharge gratuitement sur iPhone et iPad.',
    '{n} key exercises, right here on the web: turn the lifter, slow the rep down and see exactly which muscles do the work.':
        '{n} exercices clés, ici même sur le web\xa0: fais tourner l’athlète, ralentis la répétition et découvre exactement quels muscles travaillent.',
    '{n} stretches':
        '{n} étirements',
    '{n} stretches and warm-up drills':
        '{n} étirements et échauffements',
    '{n} stretches and warm-up drills on a moving 3D body, sorted by muscle: neck, shoulders, chest, back, hips, hamstrings and calves, with cues and hold times.':
        '{n} étirements et échauffements sur un corps 3D en mouvement, par muscle\xa0: cou, épaules, pectoraux, dos, hanches, ischio-jambiers, mollets. Consignes et durées.',
    '{s} seconds':
        '{s} secondes',
    '{s} seconds each side':
        '{s} secondes de chaque côté',
}
