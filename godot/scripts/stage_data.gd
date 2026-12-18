extends RefCounted

const STAGES := [
	{"name":"딸기 언덕", "desc":"점프와 정권을 배워요", "bg":"res://assets/backgrounds/stage01.jpg", "speed":330.0, "duration":45.0, "ground":Color(0.48,0.26,0.14), "frost":Color(1.0,0.48,0.67), "density":0.72, "seed":101},
	{"name":"와플 다리", "desc":"구덩이는 두 번 점프!", "bg":"res://assets/backgrounds/stage02.jpg", "speed":350.0, "duration":50.0, "ground":Color(0.62,0.38,0.18), "frost":Color(1.0,0.72,0.45), "density":0.78, "seed":202},
	{"name":"마시멜로 동굴", "desc":"벽은 정권으로 뿅!", "bg":"res://assets/backgrounds/stage03.jpg", "speed":365.0, "duration":52.0, "ground":Color(0.42,0.25,0.48), "frost":Color(0.78,0.55,1.0), "density":0.84, "seed":303},
	{"name":"민트 숲", "desc":"젤리 몬스터를 만나요", "bg":"res://assets/backgrounds/stage04.jpg", "speed":380.0, "duration":55.0, "ground":Color(0.35,0.45,0.25), "frost":Color(0.62,0.91,0.76), "density":0.88, "seed":404},
	{"name":"초코 강", "desc":"와플 발판을 건너요", "bg":"res://assets/backgrounds/stage05.jpg", "speed":395.0, "duration":57.0, "ground":Color(0.36,0.19,0.10), "frost":Color(0.72,0.42,0.24), "density":0.92, "seed":505},
	{"name":"사탕 공장", "desc":"자석과 질주 아이템!", "bg":"res://assets/backgrounds/stage06.jpg", "speed":410.0, "duration":60.0, "ground":Color(0.55,0.34,0.30), "frost":Color(1.0,0.62,0.78), "density":0.96, "seed":606},
	{"name":"젤리 바다", "desc":"통통 젤리로 높이 점프!", "bg":"res://assets/backgrounds/stage07.jpg", "speed":425.0, "duration":60.0, "ground":Color(0.20,0.55,0.62), "frost":Color(0.55,0.95,0.92), "density":1.0, "seed":707},
	{"name":"쿠키 설원", "desc":"미끄러운 눈길을 조심해요", "bg":"res://assets/backgrounds/stage08.jpg", "speed":440.0, "duration":63.0, "ground":Color(0.55,0.42,0.34), "frost":Color(0.94,0.98,1.0), "density":1.04, "seed":808},
	{"name":"무지개 하늘", "desc":"구름 발판과 별 젤리!", "bg":"res://assets/backgrounds/stage09.jpg", "speed":455.0, "duration":65.0, "ground":Color(0.72,0.58,0.72), "frost":Color(1.0,0.88,0.96), "density":1.08, "seed":909},
	{"name":"초코대왕 성", "desc":"정권 다섯 번으로 뿅!", "bg":"res://assets/backgrounds/stage10.jpg", "speed":470.0, "duration":70.0, "ground":Color(0.34,0.20,0.28), "frost":Color(0.72,0.45,0.95), "density":1.12, "seed":1010},
]
