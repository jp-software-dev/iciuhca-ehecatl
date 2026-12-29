@tool
extends RefCounted

# Paisajes, autos, horarios, lo que eligió el jugador y su progreso.
# Para agregar un auto, copia un bloque de AUTOS y cambia sus valores.
# La pista de cada carrera la inventa pistas.gd; aquí va solo la apariencia.
const PAISAJES: Array[Dictionary] = [
	{
		"id": "ciudad", "clases": ["deportivo", "formula"], "nombre": "Ciudad",
		"suelo": Color(0.45, 0.43, 0.4), "asfalto": Color(0.17, 0.18, 0.2),
		"barreras": [Color(0.82, 0.1, 0.12), Color(0.93, 0.93, 0.9)],
	},
	{
		"id": "nevado", "clases": ["todoterreno"], "nombre": "Nieve",
		"suelo": Color(0.74, 0.79, 0.88), "asfalto": Color(0.24, 0.27, 0.32),
		"barreras": [Color(0.1, 0.3, 0.7), Color(0.95, 0.6, 0.1)],
	},
	{
		"id": "sonora", "clases": ["deportivo", "todoterreno", "moto"], "nombre": "Desierto",
		"suelo": Color(0.7, 0.5, 0.29), "asfalto": Color(0.25, 0.2, 0.18),
		"barreras": [Color(0.55, 0.25, 0.12), Color(0.95, 0.85, 0.6)],
	},
	{
		"id": "oaxaca", "clases": ["deportivo", "moto"], "nombre": "Costa",
		"suelo": Color(0.72, 0.6, 0.38), "asfalto": Color(0.22, 0.22, 0.24),
		"barreras": [Color(0.05, 0.6, 0.65), Color(0.95, 0.95, 0.9)],
	},
	{
		"id": "bosque", "clases": ["todoterreno", "moto"], "nombre": "Bosque",
		"suelo": Color(0.27, 0.45, 0.22), "asfalto": Color(0.2, 0.19, 0.18),
		"barreras": [Color(0.45, 0.28, 0.14), Color(0.9, 0.8, 0.35)],
	},
	{
		"id": "montana", "clases": ["todoterreno", "moto"], "nombre": "Montaña",
		"suelo": Color(0.42, 0.4, 0.34), "asfalto": Color(0.2, 0.2, 0.21),
		"barreras": [Color(0.75, 0.2, 0.1), Color(0.9, 0.9, 0.88)],
	},
	{
		"id": "selva", "clases": ["todoterreno"], "nombre": "Selva",
		"suelo": Color(0.14, 0.34, 0.14), "asfalto": Color(0.24, 0.2, 0.15),
		"barreras": [Color(0.15, 0.55, 0.2), Color(0.95, 0.75, 0.1)],
	},
	{
		"id": "canon", "clases": ["todoterreno", "moto"], "nombre": "Cañón",
		"suelo": Color(0.62, 0.32, 0.18), "asfalto": Color(0.23, 0.17, 0.15),
		"barreras": [Color(0.35, 0.16, 0.1), Color(0.95, 0.7, 0.35)],
	},
	{
		"id": "volcan", "clases": ["deportivo", "todoterreno"], "nombre": "Volcán",
		"suelo": Color(0.13, 0.11, 0.11), "asfalto": Color(0.26, 0.26, 0.28),
		"barreras": [Color(0.95, 0.35, 0.02), Color(0.25, 0.25, 0.27)],
	},
	{
		"id": "autodromo", "clases": ["formula", "deportivo", "moto"], "nombre": "Autódromo",
		"suelo": Color(0.28, 0.5, 0.25), "asfalto": Color(0.16, 0.16, 0.18),
		"barreras": [Color(0.85, 0.08, 0.1), Color(0.95, 0.95, 0.95)],
	},
]

const _AUTOS_BASE: Array[Dictionary] = [
	{
		"id": "viento", "clase": "deportivo", "precio": 0, "tipo": "calle", "nombre": "Viento", "detalle": "Equilibrado",
		"color": Color(0.85, 0.12, 0.1),
		"ajustes": {},   # usa los valores de auto.gd
	},
	{
		"id": "rayo", "clase": "deportivo", "precio": 300, "tipo": "pista", "nombre": "Rayo", "detalle": "Veloz, gira menos",
		"color": Color(0.1, 0.35, 0.85),
		"ajustes": {"velocidad_maxima": 36.0, "aceleracion": 16.0, "giro": 1.9},
	},
	{
		"id": "jaguar", "clase": "deportivo", "precio": 500, "tipo": "pista", "nombre": "Cometa", "detalle": "Derrapa fácil",
		"color": Color(0.95, 0.65, 0.05),
		"ajustes": {"velocidad_maxima": 28.0, "agarre": 6.0, "agarre_derrape": 0.9, "giro_derrape": 1.6},
	},
	{
		"id": "aguila", "clase": "deportivo", "precio": 1200, "tipo": "pista", "nombre": "Halcón", "detalle": "El más completo",
		"color": Color(0.45, 0.12, 0.6),
		"ajustes": {"velocidad_maxima": 35.0, "aceleracion": 22.0, "agarre": 9.0, "giro": 2.3},
	},
	{
		"id": "bisonte", "clase": "todoterreno", "precio": 0, "tipo": "todoterreno", "nombre": "Bisonte", "detalle": "Todoterreno firme",
		"color": Color(0.3, 0.42, 0.18),
		"ajustes": {"velocidad_maxima": 27.0, "aceleracion": 20.0, "agarre": 11.0},
	},
	{
		"id": "titan", "clase": "todoterreno", "precio": 1000, "tipo": "todoterreno", "nombre": "Gigante", "detalle": "Todoterreno potente",
		"color": Color(0.9, 0.38, 0.05),
		"ajustes": {"velocidad_maxima": 32.0, "aceleracion": 24.0, "agarre": 12.0, "giro": 2.4},
	},
	{
		"id": "flecha", "clase": "formula", "precio": 0, "tipo": "formula", "nombre": "Flecha", "detalle": "Fórmula ágil",
		"color": Color(0.85, 0.1, 0.35),
		"ajustes": {"velocidad_maxima": 35.0, "aceleracion": 23.0, "agarre": 11.0, "giro": 2.4},
	},
	{
		"id": "centella", "clase": "formula", "precio": 900, "tipo": "formula", "nombre": "Centella", "detalle": "Fórmula veloz",
		"color": Color(0.05, 0.65, 0.75),
		"ajustes": {"velocidad_maxima": 39.0, "aceleracion": 26.0, "agarre": 12.0, "giro": 2.5},
	},
	{
		"id": "avispa", "clase": "moto", "precio": 0, "tipo": "moto", "nombre": "Avispa", "detalle": "Moto ligera",
		"color": Color(0.95, 0.75, 0.05),
		"ajustes": {"velocidad_maxima": 31.0, "aceleracion": 24.0, "agarre": 9.0, "giro": 2.7},
	},
	{
		"id": "cuervo", "clase": "moto", "precio": 700, "tipo": "moto", "nombre": "Cuervo", "detalle": "Moto de carreras",
		"color": Color(0.12, 0.12, 0.16),
		"ajustes": {"velocidad_maxima": 37.0, "aceleracion": 27.0, "agarre": 10.0, "giro": 2.8},
	},
	{
		"id": "relampago", "clase": "deportivo", "precio": 2000, "tipo": "pista", "nombre": "Relámpago", "detalle": "Súper deportivo",
		"color": Color(0.1, 0.75, 0.3),
		"ajustes": {"velocidad_maxima": 39.0, "aceleracion": 25.0, "agarre": 10.0, "giro": 2.3},
	},
	{
		"id": "mamut", "clase": "todoterreno", "precio": 1800, "tipo": "camion", "nombre": "Mamut", "detalle": "Camión gigante",
		"color": Color(0.15, 0.3, 0.6),
		"ajustes": {"velocidad_maxima": 34.0, "aceleracion": 23.0, "agarre": 13.0, "giro": 2.2},
	},
	{
		"id": "vibora", "clase": "moto", "precio": 1400, "tipo": "moto_pista", "nombre": "Cascabel", "detalle": "Súper moto",
		"color": Color(0.85, 0.05, 0.15),
		"ajustes": {"velocidad_maxima": 41.0, "aceleracion": 29.0, "agarre": 11.0, "giro": 2.8},
	},
	# Aéreos: "agarre" es la maniobra; "vida" y "cadencia" (disparos por segundo) son del combate.
	{
		"id": "saeta", "clase": "jet", "precio": 0, "tipo": "jet", "nombre": "Saeta", "detalle": "Caza ligero",
		"color": Color(0.6, 0.65, 0.72),
		"ajustes": {"velocidad_maxima": 60.0, "agarre": 1.3, "vida": 100.0, "cadencia": 5.0},
	},
	{
		"id": "condor", "clase": "jet", "precio": 1500, "tipo": "jet", "nombre": "Cóndor", "detalle": "Caza pesado",
		"color": Color(0.2, 0.24, 0.32),
		"ajustes": {"velocidad_maxima": 70.0, "agarre": 1.5, "vida": 150.0, "cadencia": 7.0},
	},
	{
		"id": "libelula", "clase": "helicoptero", "precio": 0, "tipo": "heli", "nombre": "Libélula", "detalle": "Helicóptero ágil",
		"color": Color(0.25, 0.5, 0.3),
		"ajustes": {"velocidad_maxima": 34.0, "agarre": 1.7, "vida": 120.0, "cadencia": 4.0},
	},
	{
		"id": "tabano", "clase": "helicoptero", "precio": 1200, "tipo": "heli", "nombre": "Tábano", "detalle": "Helicóptero artillado",
		"color": Color(0.5, 0.15, 0.12),
		"ajustes": {"velocidad_maxima": 40.0, "agarre": 1.9, "vida": 180.0, "cadencia": 6.5},
	},
]

# El resto de cada clase (hasta 10): nombre y color. Sus valores suben de
# parejo entre el primero y un tope, y su diseño cambia (ver variante()).
const _MAS := {
	"deportivo": [["Llovizna", "f2f2f2"], ["Ocelote", "d9a400"], ["Turquesa", "1f4fd1"], ["Carbón", "2b2b30"], ["Amanecer", "e0479e"]],
	"todoterreno": [["Coyote", "b08653"], ["Roca", "6b6f76"], ["Venado", "a3150f"], ["Jabalí", "4a3a2a"], ["Glaciar", "9fd3e8"], ["Tejón", "c98a1b"], ["Coloso", "1c1c20"]],
	"formula": [["Ráfaga Uno", "f25c05"], ["Cumbre", "2a9d3a"], ["Cénit", "6a2fbf"], ["Destello", "e8e8ee"], ["Ápice", "d11149"], ["Cometín", "ffd000"], ["Penumbra", "123a8c"], ["Amatista", "101014"]],
	"moto": [["Alacrán", "c95a12"], ["Libre", "1d9bb2"], ["Sombra", "33333b"], ["Chispa", "f4e409"], ["Mantis", "4caf1f"], ["Remolino", "2455c3"], ["Fénix", "e8361b"]],
	"jet": [["Gavilán", "8a9a5b"], ["Aguijón", "c2a14a"], ["Vendaval", "3d6fb6"], ["Lechuza", "d8d8d8"], ["Relámpago X", "20a060"], ["Tormenta", "4b4f6b"], ["Obsidiana", "17171c"], ["Quetzal", "0f9d8a"]],
	"helicoptero": [["Zumbador", "d4b000"], ["Moscardón", "3f5d7d"], ["Colibrí", "17a398"], ["Cigarra", "e59500"], ["Grillo", "5b2a86"], ["Halcón Gris", "7d8597"], ["Búho Real", "8d0801"], ["Vigía", "22333b"]],
}
# [primero, tope] de cada valor, por clase.
const _RANGOS := {
	"deportivo": {"tipos": ["calle", "pista"], "velocidad_maxima": [31.0, 40.0], "aceleracion": [17.0, 26.0], "agarre": [8.0, 11.0], "giro": [2.1, 2.5]},
	"todoterreno": {"tipos": ["todoterreno", "camion"], "velocidad_maxima": [28.0, 36.0], "aceleracion": [20.0, 27.0], "agarre": [11.0, 14.0], "giro": [2.1, 2.5]},
	"formula": {"tipos": ["formula"], "velocidad_maxima": [36.0, 44.0], "aceleracion": [24.0, 30.0], "agarre": [11.0, 14.0], "giro": [2.4, 2.7]},
	"moto": {"tipos": ["moto", "moto_pista"], "velocidad_maxima": [32.0, 42.0], "aceleracion": [24.0, 30.0], "agarre": [9.0, 12.0], "giro": [2.7, 2.9]},
	"jet": {"tipos": ["jet"], "velocidad_maxima": [62.0, 82.0], "agarre": [1.3, 1.8], "vida": [110.0, 220.0], "cadencia": [5.5, 9.0]},
	"helicoptero": {"tipos": ["heli"], "velocidad_maxima": [35.0, 48.0], "agarre": [1.7, 2.2], "vida": [130.0, 250.0], "cadencia": [4.5, 8.0]},
}
static var AUTOS: Array[Dictionary] = _lista_de_autos()


static func _lista_de_autos() -> Array[Dictionary]:
	var lista: Array[Dictionary] = _AUTOS_BASE.duplicate()
	for clase: String in _MAS:
		var nombres: Array = _MAS[clase]
		var rango: Dictionary = _RANGOS[clase]
		for k in nombres.size():
			var parte := float(k + 1) / nombres.size()
			var ajustes := {}
			for propiedad in rango:
				if propiedad != "tipos":
					ajustes[propiedad] = snappedf(lerpf(rango[propiedad][0], rango[propiedad][1], parte), 0.1)
			lista.append({"id": "%s_%d" % [clase, k], "clase": clase, "precio": 500 + 300 * k,
				"tipo": rango.tipos[k % rango.tipos.size()], "nombre": nombres[k][0],
				"detalle": "Serie %d" % (k + 1), "color": Color(nombres[k][1]), "ajustes": ajustes})
	return lista


# Lugar del vehículo dentro de su clase (0 a 9): cambia los detalles del modelo.
static func variante(i: int) -> int:
	var n := 0
	for k in i:
		if AUTOS[k].clase == AUTOS[i].clase:
			n += 1
	return n


# La misma pista con distinta luz. "sol" son los grados (altura, rumbo).
const Ambiente := preload("res://scripts/ambiente.gd")
const HORARIOS := Ambiente.HORAS

# Cada nivel de mejora suma "extra" a esa propiedad del auto.
const MEJORAS: Array[Dictionary] = [
	{"id": "motor", "nombre": "Motor (velocidad)", "propiedad": "velocidad_maxima", "extra": 1.5},
	{"id": "turbo", "nombre": "Turbo (aceleración)", "propiedad": "aceleracion", "extra": 2.0, "clases": TIERRA},
	{"id": "llantas", "nombre": "Llantas (agarre)", "propiedad": "agarre", "extra": 1.0, "clases": TIERRA},
	{"id": "frenos", "nombre": "Frenos", "propiedad": "frenado", "extra": 5.0, "clases": TIERRA},
	{"id": "derrape", "nombre": "Control de derrape", "propiedad": "giro_derrape", "extra": 0.08, "clases": TIERRA},
	{"id": "maniobra", "nombre": "Maniobra (giro en el aire)", "propiedad": "agarre", "extra": 0.1, "clases": AEREAS},
	{"id": "nitro", "nombre": "Nitro (dura más)", "propiedad": "gasto_nitro", "extra": -0.04},
	{"id": "recarga", "nombre": "Recarga de nitro", "propiedad": "recarga_nitro", "extra": 0.012},
	{"id": "blindaje", "nombre": "Blindaje (aguanta más)", "propiedad": "vida", "extra": 20.0, "clases": AEREAS},
	{"id": "canon", "nombre": "Metralleta (cadencia)", "propiedad": "cadencia", "extra": 0.8, "clases": AEREAS},
	{"id": "misiles", "nombre": "Misiles (+2 de carga)", "propiedad": "misiles", "extra": 2.0, "clases": AEREAS},
	{"id": "recarga_misil", "nombre": "Recarga de misiles", "propiedad": "recarga_misil", "extra": -0.6, "clases": AEREAS},
]
const TIERRA := ["deportivo", "todoterreno", "formula", "moto"]

# Color del fuego del nitro.
const ESTELAS: Array[Dictionary] = [
	{"id": "azul", "nombre": "Azul", "precio": 0, "color": Color(0.3, 0.75, 1.0)},
	{"id": "fuego", "nombre": "Fuego", "precio": 100, "color": Color(1.0, 0.45, 0.05)},
	{"id": "verde", "nombre": "Verde", "precio": 150, "color": Color(0.3, 1.0, 0.35)},
	{"id": "violeta", "nombre": "Violeta", "precio": 150, "color": Color(0.75, 0.3, 1.0)},
	{"id": "rosa", "nombre": "Rosa", "precio": 200, "color": Color(1.0, 0.25, 0.6)},
]
static var estelas: Array = ["azul"]   # compradas
static var estela := "azul"            # puesta
static var modo_aire := "jet"          # "jet" o "helicoptero"
static var modo_cross := "moto"        # "moto" o "todoterreno"

const AEREAS := ["jet", "helicoptero"]
const COSTO_MEJORA := [100, 200, 350, 500, 700]   # nivel 1 al 5

# "original" usa el color propio de cada auto.
const PINTURAS: Array[Dictionary] = [
	{"id": "original", "nombre": "Original", "precio": 0, "color": Color.BLACK},
	{"id": "negro", "nombre": "Negro", "precio": 80, "color": Color(0.06, 0.06, 0.08)},
	{"id": "blanco", "nombre": "Blanco", "precio": 80, "color": Color(0.93, 0.94, 0.96)},
	{"id": "rosa", "nombre": "Magenta", "precio": 120, "color": Color(0.89, 0.0, 0.48)},
	{"id": "jade", "nombre": "Verde", "precio": 120, "color": Color(0.0, 0.66, 0.42)},
	{"id": "oro", "nombre": "Oro", "precio": 300, "color": Color(0.95, 0.75, 0.2)},
]

const GRATIS := ["viento", "bisonte", "flecha", "avispa", "saeta", "libelula"]   # uno por clase
const AUTO_INICIAL := {"deportivo": 0, "todoterreno": 4, "formula": 6, "moto": 8, "jet": 13, "helicoptero": 15}
static var comprados: Array = GRATIS.duplicate()
static var auto_de := AUTO_INICIAL.duplicate()   # elegido en cada clase
const NOMBRE_CLASE := {"deportivo": "deportivos", "todoterreno": "camionetas", "formula": "fórmulas",
	"moto": "motos", "jet": "jets", "helicoptero": "helicópteros"}
static var pinturas: Array = ["original"]    # pinturas compradas
static var pintura_de := {}                  # id de auto -> id de pintura
static var niveles_mejora := {}              # "auto/mejora" -> 0 a 3

static var horario := 0
static var puesto := 0     # el último vehículo que elegiste: sale en la portada
static var clima := "despejado"
static var paisaje := 0
static var auto := 0

# ---------- Campeonato: copas de 10 niveles, sin fin ----------
const NIVELES_POR_PAISAJE := 10
const PREMIOS := [120, 80, 55, 25, 20, 15]   # monedas según el lugar, más 4 por nivel

const PUNTOS_COPA := [10, 7, 5]   # solo se avanza del 1.° al 3.°
const BONO_COPA := [500, 300, 150]
const MEDALLAS := ["Oro", "Plata", "Bronce"]

static var nombre := ""      # el que sale en las listas
static var trofeos := [0, 0, 0]   # uno por carrera en el podio: oro, plata, bronce
static var copa_puntos := 0
static var copas := [0, 0, 0]   # oro, plata, bronce
static var carrera := false   # false = contrarreloj
static var nivel := 0         # siguiente nivel por ganar
static var nivel_actual := 0  # el que se está corriendo
static var monedas := 0
static var semilla := 0       # orden al azar de los paisajes
static var ruta_progreso := "user://progreso.cfg"


# Los niveles no se acaban. Paisaje y clase salen al azar pero quedan fijos
# para cada nivel: cada 5 niveles aparecen los 5 paisajes, revueltos.
static func paisaje_de(n: int) -> int:
	var azar := RandomNumberGenerator.new()
	@warning_ignore("integer_division")
	azar.seed = hash([semilla, n / PAISAJES.size()])
	var orden := range(PAISAJES.size())
	for i in range(orden.size() - 1, 0, -1):
		var j := azar.randi_range(0, i)
		var temporal: int = orden[i]
		orden[i] = orden[j]
		orden[j] = temporal
	return orden[n % PAISAJES.size()]


# Todos corren con la misma clase de vehículo, según el paisaje.
static func clase_de(n: int) -> String:
	var clases: Array = PAISAJES[paisaje_de(n)].clases
	return clases[absi(hash([semilla, n, "clase"])) % clases.size()]


static func copa_de(n: int) -> int:
	@warning_ignore("integer_division")
	return n / NIVELES_POR_PAISAJE + 1


const Pistas := preload("res://scripts/pistas.gd")
static var pista: Dictionary = {}   # el circuito que se está corriendo
static var semilla_pista := 0


static func generar_pista(numero: int, celdas: int) -> void:
	# Si un circuito sale sin atajo, se prueba con otro.
	for intento in 12:
		semilla_pista = numero + intento
		pista = Pistas.generar(semilla_pista, celdas)
		if not pista.atajo.is_empty():
			break


# Deja listo el paisaje y un horario al azar para el nivel que toca.
static func preparar_carrera() -> void:
	carrera = true
	modo_motos = false
	nivel_actual = nivel
	# Pista nueva en cada carrera (también al repetir), más larga según el nivel.
	@warning_ignore("integer_division")
	generar_pista(randi(), clampi(5 + nivel / 3 + randi_range(-1, 1), 5, 13))
	paisaje = paisaje_de(nivel_actual)
	auto = auto_de[clase_de(nivel_actual)]
	horario = randi() % HORARIOS.size()
	clima = clima_para(PAISAJES[paisaje].id)


# Carrera de motos en asfalto, con sus propios niveles.
static func preparar_motos() -> void:
	carrera = true
	modo_motos = true
	nivel_actual = nivel_motopista
	@warning_ignore("integer_division")
	generar_pista(randi(), clampi(6 + nivel_motopista / 3 + randi_range(-1, 1), 5, 13))
	var lugares: Array[int] = []
	for p in PAISAJES.size():
		if "moto" in PAISAJES[p].clases:
			lugares.append(p)
	paisaje = lugares.pick_random()
	auto = auto_de.moto
	horario = randi() % HORARIOS.size()
	clima = clima_para(PAISAJES[paisaje].id)


# Contrarreloj: pista, horario y clase al azar.
static func preparar_contrarreloj() -> void:
	carrera = false
	modo_motos = false
	generar_pista(randi(), randi_range(6, 12))
	paisaje = randi() % PAISAJES.size()
	auto = auto_de[PAISAJES[paisaje].clases.pick_random()]
	horario = randi() % HORARIOS.size()
	clima = clima_para(PAISAJES[paisaje].id)


# La mitad de las veces despeja; lo demás según lo que cabe en el paisaje.
static func clima_para(id: String) -> String:
	if randf() < 0.5:
		return "despejado"
	var otros := ["nublado", "lluvia"]
	if id == "nevado":
		otros = ["nublado", "nevada", "nevada"]
	elif id in ["sonora", "canon", "volcan"]:
		otros = ["nublado"]
	elif id == "montana":
		otros = ["nublado", "lluvia", "nevada"]
	return otros.pick_random()


static func elegir_auto(i: int) -> void:
	if AUTOS[i].id in comprados:
		auto = i
		auto_de[AUTOS[i].clase] = i
		puesto = i
	guardar_progreso()


# Suma puntos al ganar un nivel. Al cerrar la copa regresa su aviso y paga el bono.
static func avanzar_nivel(lugar: int) -> String:
	copa_puntos += PUNTOS_COPA[lugar - 1]
	nivel += 1
	if nivel % NIVELES_POR_PAISAJE != 0:
		return ""
	var medalla := 2
	if copa_puntos >= 85:
		medalla = 0
	elif copa_puntos >= 65:
		medalla = 1
	copas[medalla] += 1
	monedas += BONO_COPA[medalla]
	var aviso := "Copa %d: %s  (%d puntos)  +%d monedas" % [
		copa_de(nivel - 1), MEDALLAS[medalla], copa_puntos, BONO_COPA[medalla]]
	copa_puntos = 0
	return aviso


static func cargar_progreso() -> void:
	var archivo := ConfigFile.new()
	if archivo.load(ruta_progreso) == OK:
		nivel = archivo.get_value("campeonato", "nivel", 0)
		monedas = archivo.get_value("campeonato", "monedas", 0)
		semilla = archivo.get_value("campeonato", "semilla", 0)
	nombre = archivo.get_value("jugador", "nombre", "")
	trofeos = archivo.get_value("jugador", "trofeos", [0, 0, 0])
	copa_puntos = archivo.get_value("campeonato", "copa_puntos", 0)
	copas = archivo.get_value("campeonato", "copas", [0, 0, 0])
	comprados = archivo.get_value("tienda", "autos", [])
	for id in GRATIS:
		if not id in comprados:
			comprados.append(id)
	pinturas = archivo.get_value("tienda", "pinturas", ["original"])
	pintura_de = archivo.get_value("tienda", "pintura_de", {})
	niveles_mejora = archivo.get_value("tienda", "mejoras", {})
	estelas = archivo.get_value("tienda", "estelas", ["azul"])
	estela = archivo.get_value("tienda", "estela", "azul")
	puesto = clampi(archivo.get_value("tienda", "puesto", 0), 0, AUTOS.size() - 1)
	nivel_aire = archivo.get_value("campeonato", "nivel_aire", 0)
	nivel_heli = archivo.get_value("campeonato", "nivel_heli", 0)
	nivel_moto = archivo.get_value("campeonato", "nivel_moto", 0)
	nivel_4x4 = archivo.get_value("campeonato", "nivel_4x4", 0)
	nivel_motopista = archivo.get_value("campeonato", "nivel_motopista", 0)
	var guardados: Dictionary = archivo.get_value("tienda", "auto_de", {})
	auto_de = AUTO_INICIAL.duplicate()
	for clase in auto_de:
		var i: int = guardados.get(clase, auto_de[clase])
		if i >= 0 and i < AUTOS.size() and AUTOS[i].clase == clase and AUTOS[i].id in comprados:
			auto_de[clase] = i
	if semilla == 0:
		semilla = randi_range(1, 1000000)
		guardar_progreso()


static func guardar_progreso() -> void:
	var archivo := ConfigFile.new()
	archivo.set_value("jugador", "nombre", nombre)
	archivo.set_value("jugador", "trofeos", trofeos)
	archivo.set_value("campeonato", "nivel", nivel)
	archivo.set_value("campeonato", "monedas", monedas)
	archivo.set_value("campeonato", "semilla", semilla)
	archivo.set_value("campeonato", "copa_puntos", copa_puntos)
	archivo.set_value("campeonato", "copas", copas)
	archivo.set_value("tienda", "autos", comprados)
	archivo.set_value("tienda", "pinturas", pinturas)
	archivo.set_value("tienda", "pintura_de", pintura_de)
	archivo.set_value("tienda", "mejoras", niveles_mejora)
	archivo.set_value("tienda", "estelas", estelas)
	archivo.set_value("tienda", "estela", estela)
	archivo.set_value("tienda", "auto_de", auto_de)
	archivo.set_value("tienda", "puesto", puesto)
	archivo.set_value("campeonato", "nivel_aire", nivel_aire)
	archivo.set_value("campeonato", "nivel_heli", nivel_heli)
	archivo.set_value("campeonato", "nivel_moto", nivel_moto)
	archivo.set_value("campeonato", "nivel_4x4", nivel_4x4)
	archivo.set_value("campeonato", "nivel_motopista", nivel_motopista)
	var error := archivo.save(ruta_progreso)
	if error != OK:
		push_warning("No se pudo guardar el progreso: %s" % error_string(error))


# ---------- Tienda ----------
static func _pagar(precio: int) -> bool:
	if monedas < precio:
		return false
	monedas -= precio
	return true


static func comprar_auto(i: int) -> void:
	var id: String = AUTOS[i].id
	if not id in comprados and _pagar(AUTOS[i].precio):
		comprados.append(id)
	elegir_auto(i)


static func nivel_mejora(i: int, mejora: int) -> int:
	return niveles_mejora.get("%s/%s" % [AUTOS[i].id, MEJORAS[mejora].id], 0)


static func comprar_mejora(i: int, mejora: int) -> void:
	var n := nivel_mejora(i, mejora)
	if AUTOS[i].id in comprados and n < COSTO_MEJORA.size() and _pagar(COSTO_MEJORA[n]):
		niveles_mejora["%s/%s" % [AUTOS[i].id, MEJORAS[mejora].id]] = n + 1
	guardar_progreso()


# Compra la pintura si hace falta y la pone en ese auto.
static func usar_pintura(i: int, p: int) -> void:
	var id: String = PINTURAS[p].id
	if not id in pinturas and _pagar(PINTURAS[p].precio):
		pinturas.append(id)
	if id in pinturas:
		pintura_de[AUTOS[i].id] = id
	guardar_progreso()


# Índices de MEJORAS que le sirven a ese vehículo.
static func mejoras_de(i: int) -> Array[int]:
	var lista: Array[int] = []
	for m in MEJORAS.size():
		if AUTOS[i].clase in MEJORAS[m].get("clases", [AUTOS[i].clase]):
			lista.append(m)
	return lista


# Compra la estela si hace falta y la pone.
static func usar_estela(p: int) -> void:
	var id: String = ESTELAS[p].id
	if not id in estelas and _pagar(ESTELAS[p].precio):
		estelas.append(id)
	if id in estelas:
		estela = id
	guardar_progreso()


# Valor de un vehículo con sus mejoras ya puestas.
static func valor(i: int, propiedad: String, base: float) -> float:
	var total: float = AUTOS[i].ajustes.get(propiedad, base)
	for m in mejoras_de(i):
		if MEJORAS[m].propiedad == propiedad:
			total += MEJORAS[m].extra * nivel_mejora(i, m)
	return total


# Qué tan rápido corre cada rival respecto a ti (con tus mejoras). Casi siempre
# puedes ganarles; en algunas carreras sale uno fuerte que sí te puede ganar.
# Regresa [factor, es_fuerte] por cada rival.
static func factores_rivales(cuantos: int, dificultad: float) -> Array:
	var lista := []
	for k in cuantos:
		lista.append([randf_range(0.86, 0.93) + dificultad * 0.05, false])
	# Que te gane un rival es la excepción: todo va a tu favor.
	if randf() < lerpf(0.12, 0.25, dificultad):
		lista[randi() % cuantos] = [randf_range(1.03, 1.07), true]
	return lista


static var ultimos := []   # paisajes recientes, para no repetirlos


static func lugar_nuevo(lugares: Array) -> String:
	var libres := lugares.filter(func(l): return not l in ultimos)
	var elegido: String = (libres if libres else lugares).pick_random()
	ultimos.append(elegido)
	if ultimos.size() > mini(3, lugares.size() - 1):
		ultimos.pop_front()
	return elegido


static var nivel_aire := 0   # misiones ganadas con jets
static var nivel_heli := 0   # misiones ganadas con helicópteros
static var nivel_moto := 0   # carreras de motocross ganadas
static var nivel_4x4 := 0    # carreras de montaña ganadas
static var nivel_motopista := 0   # carreras de motos en asfalto ganadas
static var modo_motos := false    # la carrera en curso es de motos


# Cuántos niveles de mejora lleva un vehículo (los enemigos aéreos suben un poco con ellos).
static func mejoras_totales(i: int) -> int:
	var total := 0
	for m in mejoras_de(i):
		total += nivel_mejora(i, m)
	return total


static func avance_mejoras(i: int) -> float:
	return float(mejoras_totales(i)) / (mejoras_de(i).size() * COSTO_MEJORA.size())


static func color_estela() -> Color:
	for e in ESTELAS:
		if e.id == estela:
			return e.color
	return ESTELAS[0].color


static func color_de(i: int) -> Color:
	var id: String = pintura_de.get(AUTOS[i].id, "original")
	for pintura in PINTURAS:
		if pintura.id == id and id != "original":
			return pintura.color
	return AUTOS[i].color
