class_name Nations
extends RefCounted
## Real nations with their usual shirt colours (no crests or badges).
## Strength = FIFA/Coca-Cola Men's World Ranking points, edition of
## 7 October 2026 (the latest full table available when this was built;
## source: the table republished at scores24.live, "FIFA World Ranking 2026").
## Squads are invented: names are random mixes of common local names.

# code: [name, ranking points, shirt, trim, shorts, name style, look]
const DATA := {
	"ESP": ["Spain", 2011.57, "#c60b1e", "#ffc400", "#1b2a6b", "es", "light"],
	"ARG": ["Argentina", 1972.80, "#75aadb", "#ffffff", "#111111", "es", "light"],
	"FRA": ["France", 1958.86, "#1d2b5a", "#ffffff", "#ffffff", "fr", "mixed"],
	"ENG": ["England", 1925.59, "#ffffff", "#1d2b5a", "#1d2b5a", "en", "mixed"],
	"POR": ["Portugal", 1807.69, "#a50d1e", "#0b6b3a", "#a50d1e", "pt", "mixed"],
	"BRA": ["Brazil", 1806.51, "#ffdc02", "#0a8a3a", "#1d4fb3", "pt", "mixed"],
	"MAR": ["Morocco", 1805.34, "#c1272d", "#0b6b3a", "#0b6b3a", "ar", "mid"],
	"BEL": ["Belgium", 1779.17, "#c8102e", "#fdda24", "#c8102e", "fr", "mixed"],
	"NED": ["Netherlands", 1778.61, "#f36c21", "#ffffff", "#f36c21", "nl", "mixed"],
	"MEX": ["Mexico", 1738.48, "#0b6b3a", "#ffffff", "#ffffff", "es", "mid"],
	"COL": ["Colombia", 1735.80, "#fcd116", "#003893", "#003893", "es", "mixed"],
	"SUI": ["Switzerland", 1725.39, "#d52b1e", "#ffffff", "#ffffff", "de", "mixed"],
	"GER": ["Germany", 1717.52, "#ffffff", "#111111", "#111111", "de", "mixed"],
	"CRO": ["Croatia", 1714.74, "#ffffff", "#d52b1e", "#ffffff", "slav", "light"],
	"ITA": ["Italy", 1713.04, "#1f5fbf", "#ffffff", "#ffffff", "it", "light"],
	"USA": ["United States", 1705.47, "#ffffff", "#1d2b5a", "#1d2b5a", "en", "mixed"],
	"JPN": ["Japan", 1684.75, "#1b2a6b", "#ffffff", "#ffffff", "jp", "asian"],
	"SEN": ["Senegal", 1648.84, "#ffffff", "#0b8a3a", "#ffffff", "wa", "dark"],
	"NOR": ["Norway", 1637.89, "#c8102e", "#ffffff", "#ffffff", "nordic", "light"],
	"URU": ["Uruguay", 1635.54, "#7ab2e1", "#111111", "#111111", "es", "light"],
	"DEN": ["Denmark", 1619.62, "#c8102e", "#ffffff", "#ffffff", "nordic", "light"],
	"AUT": ["Austria", 1600.66, "#ed2939", "#ffffff", "#ffffff", "de", "light"],
	"IRN": ["Iran", 1597.31, "#ffffff", "#da0000", "#ffffff", "fa", "mid"],
	"ECU": ["Ecuador", 1587.07, "#ffdd00", "#034ea2", "#034ea2", "es", "mixed"],
	"EGY": ["Egypt", 1585.86, "#c8102e", "#ffffff", "#ffffff", "ar", "mid"],
	"AUS": ["Australia", 1580.52, "#ffcd00", "#00843d", "#00843d", "en", "mixed"],
	"CAN": ["Canada", 1575.31, "#d52b1e", "#ffffff", "#d52b1e", "en", "mixed"],
	"ALG": ["Algeria", 1574.77, "#ffffff", "#0b6b3a", "#ffffff", "ar", "mid"],
	"CIV": ["Côte d'Ivoire", 1569.32, "#f77f00", "#009e60", "#ffffff", "wa", "dark"],
	"NGA": ["Nigeria", 1567.97, "#0b8a4a", "#ffffff", "#0b8a4a", "ng", "dark"],
	"TUR": ["Türkiye", 1563.54, "#e30a17", "#ffffff", "#ffffff", "tr", "mid"],
	"KOR": ["South Korea", 1562.49, "#c8102e", "#111111", "#111111", "kr", "asian"],
	"PAR": ["Paraguay", 1552.30, "#d52b1e", "#ffffff", "#1b2a6b", "es", "mid"],
	"SWE": ["Sweden", 1543.80, "#fecc00", "#006aa7", "#006aa7", "nordic", "light"],
	"UKR": ["Ukraine", 1535.27, "#ffd500", "#005bbb", "#ffd500", "slav", "light"],
	"POL": ["Poland", 1514.58, "#ffffff", "#dc143c", "#dc143c", "slav", "light"],
	"HUN": ["Hungary", 1511.24, "#cd2a3e", "#ffffff", "#ffffff", "hu", "light"],
	"WAL": ["Wales", 1510.37, "#c8102e", "#00ab39", "#c8102e", "en", "light"],
	"COD": ["DR Congo", 1506.37, "#007fff", "#f7d618", "#007fff", "ca", "dark"],
	"GRE": ["Greece", 1498.71, "#0d5eaf", "#ffffff", "#0d5eaf", "gr", "light"],
	"CMR": ["Cameroon", 1485.30, "#007a5e", "#ce1126", "#ce1126", "ca", "dark"],
	"SCO": ["Scotland", 1483.57, "#1b2a6b", "#ffffff", "#ffffff", "en", "light"],
	"SRB": ["Serbia", 1482.24, "#c6363c", "#ffffff", "#0c4076", "slav", "light"],
	"SVK": ["Slovakia", 1477.34, "#ffffff", "#0b4ea2", "#0b4ea2", "slav", "light"],
	"PAN": ["Panama", 1476.97, "#d21034", "#ffffff", "#d21034", "es", "mixed"],
	"MLI": ["Mali", 1474.14, "#14b53a", "#fcd116", "#14b53a", "wa", "dark"],
	"RSA": ["South Africa", 1468.88, "#ffb612", "#007a4d", "#007a4d", "ea", "mixed"],
	"VEN": ["Venezuela", 1465.87, "#7a1f2b", "#ffffff", "#ffffff", "es", "mixed"],
	"CHI": ["Chile", 1458.97, "#d52b1e", "#ffffff", "#1b2a6b", "es", "mid"],
	"CZE": ["Czechia", 1457.12, "#d7141a", "#ffffff", "#ffffff", "slav", "light"],
	"PER": ["Peru", 1450.95, "#ffffff", "#d91023", "#ffffff", "es", "mid"],
	"CRC": ["Costa Rica", 1444.85, "#c8102e", "#002b7f", "#002b7f", "es", "mid"],
	"KSA": ["Saudi Arabia", 1443.17, "#ffffff", "#006c35", "#ffffff", "ar", "mid"],
	"UZB": ["Uzbekistan", 1416.61, "#ffffff", "#0099b5", "#ffffff", "uz", "mid"],
	"QAT": ["Qatar", 1416.47, "#8a1538", "#ffffff", "#ffffff", "ar", "mid"],
	"TUN": ["Tunisia", 1415.38, "#e70013", "#ffffff", "#ffffff", "ar", "mid"],
	"BFA": ["Burkina Faso", 1407.80, "#009e49", "#ef2b2d", "#ffffff", "wa", "dark"],
	"IRQ": ["Iraq", 1400.91, "#ffffff", "#007a3d", "#ffffff", "ar", "mid"],
	"UAE": ["United Arab Emirates", 1376.95, "#ffffff", "#c8102e", "#ffffff", "ar", "mid"],
	"CPV": ["Cape Verde", 1373.58, "#003893", "#f7d116", "#003893", "pt", "dark"],
	"JAM": ["Jamaica", 1361.97, "#fed100", "#009b3a", "#111111", "en", "dark"],
	"GHA": ["Ghana", 1361.27, "#ffffff", "#111111", "#ffffff", "ng", "dark"],
	"JOR": ["Jordan", 1350.88, "#ffffff", "#ce1126", "#ffffff", "ar", "mid"],
	"BOL": ["Bolivia", 1322.19, "#007934", "#ffffff", "#ffffff", "es", "mid"],
	"OMA": ["Oman", 1302.77, "#db161b", "#ffffff", "#db161b", "ar", "mid"],
	"GUI": ["Guinea", 1296.67, "#ce1126", "#fcd116", "#fcd116", "wa", "dark"],
	"ANG": ["Angola", 1281.79, "#cc092f", "#111111", "#111111", "pt", "dark"],
	"GAB": ["Gabon", 1280.12, "#fcd116", "#009e60", "#3a75c4", "ca", "dark"],
	"SYR": ["Syria", 1279.94, "#ce1126", "#ffffff", "#ffffff", "ar", "mid"],
	"UGA": ["Uganda", 1278.26, "#fcdc04", "#111111", "#d90000", "ea", "dark"],
	"BEN": ["Benin", 1266.01, "#fcd116", "#008751", "#008751", "wa", "dark"],
	"ZAM": ["Zambia", 1260.61, "#198a00", "#ef7d00", "#198a00", "ea", "dark"],
	"PLE": ["Palestine", 1253.75, "#ffffff", "#009736", "#111111", "ar", "mid"],
	"THA": ["Thailand", 1251.42, "#1b2a6b", "#ffffff", "#1b2a6b", "sea", "asian"],
	"CHN": ["China", 1241.90, "#ee1c25", "#ffde00", "#ee1c25", "zh", "asian"],
	"BHR": ["Bahrain", 1240.30, "#ce1126", "#ffffff", "#ce1126", "ar", "mid"],
	"MOZ": ["Mozambique", 1238.23, "#d21034", "#111111", "#111111", "pt", "dark"],
	"VIE": ["Vietnam", 1231.29, "#da251d", "#ffff00", "#da251d", "sea", "asian"],
	"TJK": ["Tajikistan", 1218.88, "#ffffff", "#cc0000", "#006600", "uz", "mid"],
	"EQG": ["Equatorial Guinea", 1200.39, "#e32118", "#3e9a00", "#ffffff", "ca", "dark"],
	"KGZ": ["Kyrgyzstan", 1199.73, "#e8112d", "#ffef00", "#e8112d", "uz", "mid"],
	"MAD": ["Madagascar", 1197.24, "#fc3d32", "#007e3a", "#ffffff", "ea", "dark"],
	"COM": ["Comoros", 1192.28, "#3a75c4", "#ffc61e", "#3a75c4", "ea", "dark"],
	"LBN": ["Lebanon", 1170.30, "#ee161f", "#ffffff", "#ee161f", "ar", "mid"],
	"IDN": ["Indonesia", 1166.50, "#ce1126", "#ffffff", "#ffffff", "sea", "asian"],
	"PRK": ["North Korea", 1151.05, "#ed1c27", "#ffffff", "#ed1c27", "kr", "asian"],
	"KUW": ["Kuwait", 1098.64, "#007a3d", "#ffffff", "#007a3d", "ar", "mid"],
	"MAS": ["Malaysia", 1102.09, "#fcd116", "#010066", "#010066", "sea", "asian"],
}

const TOURNAMENTS := {
	"world": {"name": "World Nations Cup", "about": "The 32 highest ranked nations. 8 groups of 4, then round of 16, quarter finals, semis and final.",
		"teams": "top32", "groups": 8},
	"europe": {"name": "European Nations Cup", "about": "24 European nations. 6 groups of 4; the top two and the four best third placed teams reach the round of 16.",
		"teams": ["ESP", "FRA", "ENG", "POR", "BEL", "NED", "SUI", "GER", "CRO", "ITA", "NOR", "DEN", "AUT", "TUR", "SWE", "UKR", "POL", "HUN", "WAL", "GRE", "SCO", "SRB", "SVK", "CZE"], "groups": 6},
	"americas": {"name": "Americas Nations Cup", "about": "10 South American and 6 North and Central American nations. 4 groups of 4, then quarter finals.",
		"teams": ["ARG", "BRA", "COL", "URU", "ECU", "PAR", "VEN", "CHI", "PER", "BOL", "MEX", "USA", "CAN", "PAN", "CRC", "JAM"], "groups": 4},
	"africa": {"name": "African Nations Cup", "about": "24 African nations. 6 groups of 4, then a round of 16.",
		"teams": ["MAR", "SEN", "EGY", "ALG", "CIV", "NGA", "COD", "CMR", "MLI", "RSA", "TUN", "BFA", "CPV", "GHA", "GUI", "ANG", "GAB", "UGA", "BEN", "ZAM", "MOZ", "EQG", "MAD", "COM"], "groups": 6},
	"asia": {"name": "Asian Nations Cup", "about": "24 Asian nations. 6 groups of 4, then a round of 16.",
		"teams": ["JPN", "IRN", "KOR", "AUS", "KSA", "UZB", "QAT", "IRQ", "UAE", "JOR", "OMA", "SYR", "PLE", "THA", "CHN", "BHR", "VIE", "TJK", "KGZ", "LBN", "IDN", "PRK", "KUW", "MAS"], "groups": 6},
	"custom8": {"name": "Custom Cup (8 nations)", "about": "Pick any 8 nations: 2 groups of 4, then semi finals and a final.", "teams": "pick", "count": 8, "groups": 2},
	"custom16": {"name": "Custom Cup (16 nations)", "about": "Pick any 16 nations: 4 groups of 4, then quarter finals.", "teams": "pick", "count": 16, "groups": 4},
}

const FIRST := {
	"en": ["Jack", "Callum", "Harvey", "Mason", "Reece", "Lewis", "Owen", "Tyler", "Jamie", "Connor", "Ryan", "Liam", "Kyle", "Aaron", "Danny", "Josh", "Sam", "Ellis", "Rhys", "Jordan"],
	"es": ["Alejandro", "Diego", "Sergio", "Mateo", "Pablo", "Iván", "Rubén", "Adrián", "Tomás", "Joaquín", "Gonzalo", "Nicolás", "Facundo", "Martín", "Agustín", "Rodrigo", "Emiliano", "Santiago", "Hugo", "Álvaro"],
	"pt": ["João", "Tiago", "Rafael", "Gonçalo", "Diogo", "Vitor", "Caio", "Matheus", "Gabriel", "Leandro", "Renato", "Thiago", "Edson", "Wellington", "Rui", "Nuno", "Hélder", "Igor", "Murilo", "Danilo"],
	"fr": ["Théo", "Lucas", "Hugo", "Maxime", "Julien", "Romain", "Florian", "Kévin", "Yanis", "Mathis", "Bastien", "Jordan", "Clément", "Enzo", "Moussa", "Nathan", "Axel", "Loïc", "Rayan", "Quentin"],
	"de": ["Jonas", "Lukas", "Felix", "Niklas", "Tim", "Leon", "Jan", "Fabian", "Moritz", "Tobias", "Florian", "Julian", "Marvin", "Dennis", "Kevin", "Simon", "Dominik", "Philipp", "Nico", "Lars"],
	"nl": ["Daan", "Bram", "Sem", "Jesse", "Ruben", "Thijs", "Lars", "Stijn", "Joris", "Niels", "Teun", "Wout", "Milan", "Jelle", "Bas", "Koen", "Rik", "Sven", "Luuk", "Floris"],
	"it": ["Lorenzo", "Matteo", "Davide", "Simone", "Andrea", "Alessio", "Riccardo", "Stefano", "Gabriele", "Tommaso", "Luca", "Marco", "Nicolò", "Filippo", "Pietro", "Edoardo", "Michele", "Giacomo", "Daniele", "Antonio"],
	"nordic": ["Mads", "Jonas", "Emil", "Oskar", "Magnus", "Sander", "Henrik", "Viktor", "Elias", "Anton", "Rasmus", "Erik", "Tobias", "Mathias", "Isak", "Jesper", "Kasper", "Olav", "Sindre", "Linus"],
	"slav": ["Luka", "Ivan", "Marko", "Petar", "Filip", "Mateusz", "Jakub", "Tomáš", "Ondřej", "Dmytro", "Oleksandr", "Bartosz", "Nikola", "Stefan", "Dominik", "Patrik", "Mykola", "Kamil", "Josip", "Dušan"],
	"hu": ["Bence", "Dániel", "Ádám", "Máté", "Levente", "Gergő", "Balázs", "Zsolt", "Tamás", "Bálint", "Kristóf", "Péter", "Márton", "Norbert", "Csaba"],
	"gr": ["Giorgos", "Nikos", "Dimitris", "Kostas", "Yiannis", "Panagiotis", "Christos", "Vasilis", "Thanasis", "Stelios", "Manolis", "Petros", "Lefteris", "Michalis", "Andreas"],
	"tr": ["Emre", "Burak", "Mert", "Kerem", "Oğuz", "Serkan", "Yusuf", "Berk", "Can", "Eren", "Okan", "Hakan", "Tolga", "Barış", "Umut"],
	"ar": ["Youssef", "Omar", "Karim", "Mehdi", "Ahmed", "Hamza", "Bilal", "Tarek", "Amine", "Saad", "Faisal", "Rami", "Nabil", "Ziad", "Hassan", "Anas", "Walid", "Ilyas", "Sami", "Khalid"],
	"fa": ["Ali", "Reza", "Mehdi", "Hossein", "Saeed", "Amir", "Milad", "Arash", "Pouya", "Kaveh", "Babak", "Navid", "Farhad", "Sina", "Omid"],
	"wa": ["Moussa", "Ibrahima", "Cheikh", "Mamadou", "Abdoulaye", "Ousmane", "Seydou", "Lamine", "Boubacar", "Souleymane", "Idrissa", "Karamoko", "Aliou", "Bakary", "Adama", "Habib", "Fodé", "Issa", "Djibril", "Salif"],
	"ng": ["Chinedu", "Emeka", "Tunde", "Kelechi", "Uche", "Femi", "Kwame", "Kofi", "Yaw", "Ifeanyi", "Obinna", "Segun", "Kwabena", "Nnamdi", "Ebuka", "Tobi", "Kojo", "Chidi", "Ademola", "Bayo"],
	"ca": ["Jean", "Patrick", "Christian", "Arnaud", "Cédric", "Junior", "Landry", "Hervé", "Fabrice", "Serge", "Didier", "Yannick", "Brice", "Gaël", "Rodrigue", "Steve", "Franck", "Aurélien", "Ghislain", "Désiré"],
	"ea": ["Thabo", "Sipho", "Lungile", "Kagiso", "Musa", "Brian", "Allan", "Patson", "Kennedy", "Joseph", "Mandla", "Andile", "Fiston", "Hery", "Tsiry", "Nasser", "Mohamed", "Collins", "Emmanuel", "Daniel"],
	"jp": ["Haruto", "Yuto", "Sota", "Ren", "Kaito", "Daiki", "Shota", "Kenta", "Riku", "Takumi", "Yuki", "Ryota", "Kazuki", "Hiroki", "Sho", "Naoki", "Tatsuya", "Koki", "Shun", "Taiga"],
	"kr": ["Min-jun", "Seo-jun", "Ji-hoon", "Hyun-woo", "Do-yoon", "Jae-won", "Sung-min", "Tae-yang", "Woo-jin", "Dong-hyun", "Jun-ho", "Sang-woo", "Young-jae", "Kyung-min", "Chan-young"],
	"zh": ["Wei", "Hao", "Jun", "Lei", "Peng", "Yu", "Chen", "Bo", "Tao", "Jie", "Xin", "Long", "Kai", "Feng", "Yang"],
	"sea": ["Anh", "Duc", "Minh", "Tuan", "Somchai", "Anan", "Kittisak", "Arif", "Rizky", "Dimas", "Hafiz", "Faiz", "Aiman", "Nguyen", "Hieu"],
	"uz": ["Jasur", "Sardor", "Bekzod", "Otabek", "Dilshod", "Rustam", "Farrukh", "Aziz", "Timur", "Bobur", "Ulugbek", "Eldor", "Nurlan", "Aibek", "Daler"],
}

const LAST := {
	"en": ["Hartley", "Cooper", "Bennett", "Fletcher", "Holloway", "Marsh", "Pritchard", "Whitaker", "Barlow", "Ashworth", "Kendrick", "Lowe", "Sutton", "Dawson", "Ellison", "Thornton", "Mercer", "Haines", "Gibbs", "Rowland"],
	"es": ["Navarro", "Ortega", "Molina", "Delgado", "Castaño", "Ibarra", "Rivas", "Cabrera", "Medina", "Paredes", "Sosa", "Quiroga", "Villalba", "Aguado", "Montes", "Salinas", "Bustos", "Carrizo", "Peralta", "Lozano"],
	"pt": ["Teixeira", "Barbosa", "Cardoso", "Moreira", "Monteiro", "Pinheiro", "Rocha", "Correia", "Fontes", "Machado", "Tavares", "Peixoto", "Simões", "Viana", "Freitas", "Assunção", "Brandão", "Valadares", "Lacerda", "Nogueira"],
	"fr": ["Lefèvre", "Moreau", "Girard", "Fournier", "Mercier", "Bonnet", "Lambert", "Faure", "Rousseau", "Blanchard", "Gauthier", "Perrin", "Morel", "Chevalier", "Dumas", "Renaud", "Barbier", "Vidal", "Leclerc", "Marchand"],
	"de": ["Becker", "Hoffmann", "Wagner", "Krause", "Lehmann", "Brandt", "Vogel", "Hartmann", "Keller", "Seidel", "Ziegler", "Engel", "Busch", "Winter", "Kühn", "Pohl", "Frank", "Lorenz", "Graf", "Haas"],
	"nl": ["de Groot", "Bakker", "Visser", "Smit", "Mulder", "Bos", "Vos", "Peters", "Hendriks", "Dekker", "Brouwer", "van Dam", "Kok", "Jansen", "Verhoeven", "Post", "Kuipers", "Wouters", "Prins", "Huisman"],
	"it": ["Bianchi", "Marchetti", "Fontana", "Galli", "Ferrara", "Moretti", "Caruso", "Lombardi", "Testa", "Rinaldi", "Bellini", "Ruggeri", "Sala", "Farina", "Vitale", "Martini", "Gentile", "Serra", "Leone", "Longo"],
	"nordic": ["Halvorsen", "Lindqvist", "Nygaard", "Bergström", "Dahl", "Thorsen", "Sandvik", "Holm", "Strand", "Lund", "Aas", "Vik", "Berg", "Sørensen", "Nyström", "Moen", "Kvist", "Hagen", "Brekke", "Lindgren"],
	"slav": ["Novak", "Horvat", "Kovač", "Marić", "Petrović", "Nowak", "Kowalczyk", "Dvořák", "Svoboda", "Bondarenko", "Kovalenko", "Zieliński", "Jovanović", "Babić", "Hrubý", "Tkachenko", "Wójcik", "Pavlović", "Kral", "Šimić"],
	"hu": ["Nagy", "Kovács", "Tóth", "Szabó", "Horváth", "Varga", "Kiss", "Molnár", "Németh", "Farkas", "Balogh", "Papp", "Takács", "Juhász", "Mészáros"],
	"gr": ["Papadopoulos", "Georgiou", "Nikolaidis", "Konstantinou", "Ioannidis", "Vlachos", "Dimitriou", "Antoniou", "Karalis", "Makris", "Stavrou", "Pappas", "Lambrou", "Kyriakou", "Mavros"],
	"tr": ["Yılmaz", "Kaya", "Demir", "Şahin", "Çelik", "Aydın", "Öztürk", "Arslan", "Doğan", "Kılıç", "Aslan", "Koç", "Kurt", "Özdemir", "Polat"],
	"ar": ["El Amrani", "Benali", "Haddad", "Mansour", "Khalil", "Saleh", "Nasser", "Bouzid", "Rahmani", "Jaber", "Farouk", "Al Qahtani", "Ziani", "Belkacem", "Hamdan", "Ouali", "Sabri", "Tahiri", "Al Harbi", "Najjar"],
	"fa": ["Rahimi", "Karimi", "Hosseini", "Ahmadi", "Moradi", "Jafari", "Ghasemi", "Sadeghi", "Rostami", "Bagheri", "Nouri", "Zamani", "Kazemi", "Akbari", "Shirazi"],
	"wa": ["Diallo", "Traoré", "Keita", "Coulibaly", "Sow", "Camara", "Konaté", "Sissoko", "Ndiaye", "Diop", "Faye", "Bagayoko", "Sanogo", "Ouattara", "Bamba", "Cissé", "Doumbia", "Diakité", "Fofana", "Sylla"],
	"ng": ["Okonkwo", "Adeyemi", "Eze", "Nwosu", "Okafor", "Balogun", "Mensah", "Owusu", "Asante", "Amponsah", "Obi", "Adebayo", "Ogunleye", "Nwachukwu", "Agyeman", "Danso", "Oduya", "Chukwu", "Appiah", "Afolabi"],
	"ca": ["Mbala", "Nkoulou", "Etoundi", "Mbemba", "Kabongo", "Mpia", "Mavuba", "Ondoa", "Nzinga", "Ebongue", "Ekotto", "Nsimba", "Mbouma", "Obiang", "Ndong", "Bikoro", "Kalala", "Tshibola", "Matondo", "Essomba"],
	"ea": ["Mokoena", "Dlamini", "Nkosi", "Zulu", "Khumalo", "Banda", "Phiri", "Mwila", "Okello", "Ssemakula", "Rakoto", "Randria", "Andriam", "Abdallah", "Mutasa", "Ndlovu", "Sibanda", "Kasonde", "Lubega", "Chanda"],
	"jp": ["Tanaka", "Suzuki", "Watanabe", "Ito", "Yamamoto", "Nakamura", "Kobayashi", "Saito", "Matsuda", "Inoue", "Kimura", "Hayashi", "Shimizu", "Mori", "Ikeda", "Hashimoto", "Ishikawa", "Ogawa", "Fujita", "Okada"],
	"kr": ["Kim", "Lee", "Park", "Choi", "Jung", "Kang", "Cho", "Yoon", "Jang", "Lim", "Han", "Oh", "Seo", "Shin", "Kwon"],
	"zh": ["Wang", "Li", "Zhang", "Liu", "Chen", "Yang", "Huang", "Zhao", "Wu", "Zhou", "Xu", "Sun", "Ma", "Zhu", "Hu"],
	"sea": ["Tran", "Pham", "Le", "Hoang", "Vu", "Srisuk", "Wongsa", "Chaiyo", "Saputra", "Pratama", "Hidayat", "Rahman", "Ismail", "Hakim", "Yusof"],
	"uz": ["Karimov", "Rakhimov", "Tursunov", "Nazarov", "Yusupov", "Saidov", "Alimov", "Mirzaev", "Kholmatov", "Ergashev", "Abdullaev", "Sharipov", "Usmonov", "Ismoilov", "Murodov"],
}

## Home shirt patterns for nations known for them (colours only, no crests).
const PATTERNS := {"ARG": "stripes", "PAR": "stripes", "CRO": "checks"}

const LOOKS := {
	"light": [0, 0, 1, 1, 1, 2],
	"mixed": [0, 1, 1, 2, 3, 4, 5],
	"mid": [1, 2, 2, 3, 3],
	"dark": [3, 4, 4, 5, 5],
	"asian": [0, 1, 1, 2],
}


static func info(code: String) -> Dictionary:
	var d: Array = DATA[code]
	return {"code": code, "name": d[0], "points": d[1], "shirt": Color(d[2]), "trim": Color(d[3]), "shorts": Color(d[4]), "style": d[5], "look": d[6]}


static func all_codes_by_rank() -> Array:
	var c := DATA.keys()
	c.sort_custom(func(a, b): return DATA[a][1] > DATA[b][1])
	return c


## An invented squad of 11, the same every time for a nation.
static func squad(code: String) -> Array:
	var d := info(code)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(code + "squad26")
	var firsts: Array = FIRST[d.style]
	var lasts: Array = LAST[d.style]
	var used := {}
	var out := []
	var numbers := [1, 2, 4, 5, 3, 6, 8, 10, 7, 9, 11]
	for i in 11:
		var last: String = lasts[rng.randi() % lasts.size()]
		var tries := 0
		while used.has(last) and tries < 30:
			last = lasts[rng.randi() % lasts.size()]
			tries += 1
		used[last] = true
		out.append({"first": firsts[rng.randi() % firsts.size()], "last": last, "number": numbers[i],
			"skin": LOOKS[d.look][rng.randi() % LOOKS[d.look].size()], "seed": rng.randi()})
	return out


## Expected goals for a side, from the ranking points gap (simple model).
static func expected_goals(pts_for: float, pts_against: float) -> float:
	return 1.3 * exp(0.12 * (pts_for - pts_against) / 100.0)


static func team_cfg(code: String, away: bool = false) -> Dictionary:
	var d := info(code)
	var shirt: Color = d.shirt
	var trim: Color = d.trim
	var shorts: Color = d.shorts
	if away:
		shirt = d.trim
		trim = d.shirt
		shorts = d.trim if d.trim.get_luminance() < 0.8 else d.shirt
	var pattern: String = "plain" if away else PATTERNS.get(code, "plain")
	return {"code": code, "name": d.name, "shirt": shirt, "trim": trim, "shorts": shorts, "squad": squad(code), "points": d.points, "pattern": pattern}


static func clash(a: Color, b: Color) -> bool:
	return Vector3(a.r - b.r, a.g - b.g, a.b - b.b).length() < 0.35
