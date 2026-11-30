extends Node
## Catálogo central: dados das fases, plantas, inimigos e biomas.
## Valores de HP, dano, velocidade, preço e intervalos não fornecidos no planejamento
## ficam explicitamente agrupados aqui para facilitar o balanceamento posterior.

const BIOMES := {
	"Pampas": {"id": 1, "key": "pampas", "background": "res://assets/backgrounds/pampas.png", "icon": "res://assets/biome_icons/pampas.png"},
	"Cerrado": {"id": 2, "key": "cerrado", "background": "res://assets/backgrounds/cerrado.png", "icon": "res://assets/biome_icons/cerrado.png"},
	"Mata Atlântica": {"id": 3, "key": "mata_atlantica", "background": "res://assets/backgrounds/mata_atlantica.png", "icon": "res://assets/biome_icons/mata_atlantica.png"},
	"Pantanal": {"id": 4, "key": "pantanal", "background": "res://assets/backgrounds/pantanal.png", "icon": "res://assets/biome_icons/pantanal.png"},
	"Caatinga": {"id": 5, "key": "caatinga", "background": "res://assets/backgrounds/caatinga.png", "icon": "res://assets/biome_icons/caatinga.png"},
	"Amazônia": {"id": 6, "key": "amazonia", "background": "res://assets/backgrounds/amazonia.png", "icon": "res://assets/biome_icons/amazonia.png"},
}

const REGIONS := [
	{"name": "Norte", "key": "norte", "texture": "res://assets/regions/norte.png"},
	{"name": "Nordeste", "key": "nordeste", "texture": "res://assets/regions/nordeste.png"},
	{"name": "Centro-Oeste", "key": "centro_oeste", "texture": "res://assets/regions/centro_oeste.png"},
	{"name": "Sudeste", "key": "sudeste", "texture": "res://assets/regions/sudeste.png"},
	{"name": "Sul", "key": "sul", "texture": "res://assets/regions/sul.png"},
]

## Plantas com projéteis definem `projectile_max_dimension` em pixels do viewport-base.
const PLANTS := {
	"castanheira": {"name": "Castanheira", "cost": 100, "hp": 160, "aquatic": false, "kind": "shooter", "damage": 25, "attack_time": 0.78, "sprite": "res://assets/plants/castanheira_normal.png", "action": ["res://assets/plants/castanheira_acao_01.png", "res://assets/plants/castanheira_acao_02.png", "res://assets/plants/castanheira_acao_03.png", "res://assets/plants/castanheira_acao_04.png", "res://assets/plants/castanheira_acao_05.png", "res://assets/plants/castanheira_acao_06.png", "res://assets/plants/castanheira_acao_07.png"], "projectile": "res://assets/projectiles/castanha.png", "projectile_max_dimension": 20.0, "projectile_name": "castanha"},
	"coracaoDaNatureza": {"name": "Coração da Natureza", "cost": 50, "hp": 120, "aquatic": false, "kind": "producer", "produce_time": 8.0, "sprite": "res://assets/plants/coracao_da_natureza_normal.png", "action": []},
	"brisinha": {"name": "Brisinha", "cost": 50, "hp": 130, "aquatic": false, "kind": "blocker", "sprite": "res://assets/plants/brisinha_normal.png", "action": []},
	"coqueiroMaroto": {"name": "Coqueiro-maroto", "cost": 200, "hp": 180, "aquatic": false, "kind": "shooter_double", "damage": 30, "attack_time": 0.8, "sprite": "res://assets/plants/coqueiro_maroto_normal.png", "action": ["res://assets/plants/coqueiro_maroto_acao.png"], "projectile": "res://assets/projectiles/coco.png", "projectile_max_dimension": 20.0, "projectile_name": "coco"},
	"troncoMaluco": {"name": "Tronco Maluco", "cost": 225, "hp": 999999, "aquatic": false, "kind": "roller", "invincible": true, "cooldown": 30.0, "roll_speed": 70.0, "sprite": "res://assets/plants/tronco_maluco_normal.png", "action": []},
	"gotaAgua": {"name": "Gota-d'água", "cost": 50, "hp": 140, "aquatic": false, "kind": "blocker", "sprite": "res://assets/plants/gota_agua_normal.png", "action": ["res://assets/plants/gota_agua_acao.png"], "action_duration": 1.0},
	"pedregoso": {"name": "Pedregoso", "cost": 250, "hp": 999999, "aquatic": false, "kind": "roller", "invincible": true, "roll_speed": 160.0, "cooldown": 30.0, "sprite": "res://assets/plants/pedregoso_normal.png", "action": []},
	"irmaosCacto": {"name": "Irmãos Cacto", "cost": 100, "hp": 200, "aquatic": false, "kind": "slower", "sprite": "res://assets/plants/irmaos_cacto_normal.png", "action": ["res://assets/plants/irmaos_cacto_acao.png"]},
	"blob": {"name": "Blob", "cost": 125, "hp": 100, "cooldown": 30.0, "aquatic": false, "kind": "sacrifice", "sprite": "res://assets/plants/blob_normal.png", "action": ["res://assets/plants/blob_acao.png"]},
	"limpinho": {"name": "Limpinho", "cost": 100, "hp": 100, "aquatic": true, "aquatic_only": true, "kind": "sacrifice", "sprite": "res://assets/plants/limpinho_normal.png", "action": ["res://assets/plants/limpinho_acao.png"]},
	"cactuaceiro": {"name": "Cactuaceiro", "cost": 175, "hp": 220, "aquatic": false, "kind": "four_way", "damage": 40, "cooldown": 20.0, "sprite": "res://assets/plants/cactuaceiro_normal.png", "action": ["res://assets/plants/cactuaceiro_acao.png"], "projectile": "res://assets/projectiles/bola_cacto.png", "projectile_max_dimension": 20.0},
	"azedinha": {"name": "Azedinha", "cost": 125, "hp": 100, "aquatic": false, "cooldown": 30.0, "kind": "sacrifice", "sprite": "res://assets/plants/azedinha_normal.png", "action": []},
	"naoSeMova": {"name": "Não se Mova", "cost": 75, "cooldown": 30.0, "hp": 520, "aquatic": false, "kind": "wall", "sprite": "res://assets/plants/nao_se_mova_normal.png", "action": [], "degraded1": "res://assets/plants/nao_se_mova_degradado1.png", "degraded2": "res://assets/plants/nao_se_mova_degradado2.png"},
	"seringueira": {"name": "Seringueira", "cost": 125, "hp": 170, "aquatic": false, "kind": "shooter", "damage": 30, "cooldown": 2.4, "attack_time": 0.78, "sprite": "res://assets/plants/seringueira_normal.png", "action": ["res://assets/plants/seringueira_acao.png"], "projectile": "res://assets/projectiles/borracha.png", "projectile_max_dimension": 20.0, "projectile_name": "borracha"},
	"pato": {"name": "Pato", "cost": 125, "hp": 170, "aquatic": true, "aquatic_only": true, "kind": "shooter", "damage": 30, "cooldown": 2.5, "attack_time": 0.7, "sprite": "res://assets/plants/pato_normal.png", "action": ["res://assets/plants/pato_ovo.png"], "projectile": "res://assets/projectiles/ovo.png", "projectile_max_dimension": 20.0, "projectile_name": "ovo"},
}

const ENEMIES := {
	"Lixo": {"name": "Lixo", "hp": 85, "speed": 17.0, "damage": 22, "sprite": "res://assets/enemies/lixo_normal.png", "action": "res://assets/enemies/lixo_acao.png", "aquatic": true},
	"Poluentes": {"name": "Poluentes", "hp": 115, "speed": 13.0, "damage": 25, "sprite": "res://assets/enemies/poluentes_normal.png", "action": "res://assets/enemies/poluentes_acao.png", "aquatic": true},
	"Desmatamento": {"name": "Desmatamento", "hp": 175, "speed": 10.5, "damage": 30, "sprite": "res://assets/enemies/desmatamento_normal.png", "action": "res://assets/enemies/desmatamento_acao.png", "aquatic": false},
}

## Cada nível reproduz os números do documento. `water_rows` usa numeração de linhas
## 1-based (0 no documento significa nenhuma linha aquática).
const LEVELS := {
	"sudeste_centro": {"id":"sudeste_centro", "region":"Sudeste", "name":"Centro", "biome":"Cerrado", "enemies":{"Lixo":5,"Poluentes":7,"Desmatamento":5}, "dry":0, "fog":0, "water_rows":[], "plants":[], "points":500, "rows":5, "cols":9, "rewards":[{"type":"level","id":"sudeste_leste_1"},{"type":"level","id":"sudeste_oeste_1"},{"type":"level","id":"sudeste_norte_1"},{"type":"level","id":"sudeste_sul_1"}], "direction":"Centro"},
	"sudeste_leste_1": {"id":"sudeste_leste_1", "region":"Sudeste", "name":"Leste 1", "biome":"Mata Atlântica", "enemies":{"Lixo":10,"Poluentes":10,"Desmatamento":10}, "dry":0, "fog":5, "water_rows":[], "plants":["brisinha","coqueiroMaroto"], "points":1000, "rows":5, "cols":9, "rewards":[{"type":"plant","id":"coqueiroMaroto"}], "direction":"Leste"},
	"sudeste_oeste_1": {"id":"sudeste_oeste_1", "region":"Sudeste", "name":"Oeste 1", "biome":"Cerrado", "enemies":{"Lixo":7,"Poluentes":2,"Desmatamento":10}, "dry":0, "fog":0, "water_rows":[], "plants":[], "points":500, "rows":5, "cols":9, "rewards":[{"type":"level","id":"centro_oeste_leste_1"},{"type":"level","id":"sudeste_centro"}], "direction":"Oeste"},
	"sudeste_sul_1": {"id":"sudeste_sul_1", "region":"Sudeste", "name":"Sul 1", "biome":"Mata Atlântica", "enemies":{"Lixo":6,"Poluentes":4,"Desmatamento":15}, "dry":0, "fog":3, "water_rows":[], "plants":["brisinha"], "points":500, "rows":5, "cols":9, "rewards":[{"type":"level","id":"sul_norte_1"},{"type":"level","id":"sudeste_centro"}], "direction":"Sul"},
	"sudeste_norte_1": {"id":"sudeste_norte_1", "region":"Sudeste", "name":"Norte 1", "biome":"Caatinga", "enemies":{"Lixo":4,"Poluentes":10,"Desmatamento":12}, "dry":20, "fog":0, "water_rows":[], "plants":["gotaAgua"], "points":500, "rows":5, "cols":9, "rewards":[{"type":"level","id":"nordeste_sul_1"},{"type":"level","id":"sudeste_centro"}], "direction":"Norte"},

	"centro_oeste_centro": {"id":"centro_oeste_centro", "region":"Centro-Oeste", "name":"Centro", "biome":"Cerrado", "enemies":{"Lixo":5,"Poluentes":7,"Desmatamento":5}, "dry":5, "fog":0, "water_rows":[], "plants":["gotaAgua"], "points":500, "rows":5, "cols":9, "rewards":[{"type":"level","id":"centro_oeste_leste_1"},{"type":"level","id":"centro_oeste_oeste_1"},{"type":"level","id":"centro_oeste_norte_1"},{"type":"level","id":"centro_oeste_sul_1"}], "direction":"Centro"},
	"centro_oeste_leste_1": {"id":"centro_oeste_leste_1", "region":"Centro-Oeste", "name":"Leste 1", "biome":"Cerrado", "enemies":{"Lixo":10,"Poluentes":10,"Desmatamento":10}, "dry":10, "fog":0, "water_rows":[], "plants":["gotaAgua"], "points":1000, "rows":5, "cols":9, "rewards":[{"type":"level","id":"centro_oeste_centro"},{"type":"level","id":"sudeste_oeste_1"}], "direction":"Leste"},
	"centro_oeste_oeste_1": {"id":"centro_oeste_oeste_1", "region":"Centro-Oeste", "name":"Oeste 1", "biome":"Cerrado", "enemies":{"Lixo":7,"Poluentes":2,"Desmatamento":10}, "dry":15, "fog":0, "water_rows":[], "plants":["irmaosCacto"], "points":500, "rows":5, "cols":9, "rewards":[{"type":"plant","id":"irmaosCacto"}], "direction":"Oeste"},
	"centro_oeste_sul_1": {"id":"centro_oeste_sul_1", "region":"Centro-Oeste", "name":"Sul 1", "biome":"Pantanal", "enemies":{"Lixo":6,"Poluentes":4,"Desmatamento":15}, "dry":0, "fog":0, "water_rows":[3], "plants":["pato","limpinho"], "points":500, "rows":5, "cols":9, "rewards":[{"type":"plant","id":"limpinho"}], "direction":"Sul"},
	"centro_oeste_norte_1": {"id":"centro_oeste_norte_1", "region":"Centro-Oeste", "name":"Norte 1", "biome":"Amazônia", "enemies":{"Lixo":16,"Poluentes":10,"Desmatamento":10}, "dry":0, "fog":0, "water_rows":[3,4], "plants":["pato"], "points":500, "rows":6, "cols":9, "rewards":[{"type":"level","id":"norte_sul_1"},{"type":"level","id":"centro_oeste_centro"}], "direction":"Norte"},

	"sul_centro": {"id":"sul_centro", "region":"Sul", "name":"Centro", "biome":"Mata Atlântica", "enemies":{"Lixo":10,"Poluentes":7,"Desmatamento":5}, "dry":0, "fog":3, "water_rows":[], "plants":[], "points":500, "rows":5, "cols":9, "rewards":[{"type":"level","id":"sul_leste_1"},{"type":"level","id":"sul_oeste_1"},{"type":"level","id":"sul_norte_1"},{"type":"level","id":"sul_sul_1"}], "direction":"Centro"},
	"sul_leste_1": {"id":"sul_leste_1", "region":"Sul", "name":"Leste 1", "biome":"Mata Atlântica", "enemies":{"Lixo":17,"Poluentes":15,"Desmatamento":17}, "dry":0, "fog":4, "water_rows":[], "plants":["naoSeMova"], "points":1000, "rows":5, "cols":9, "rewards":[{"type":"plant","id":"naoSeMova"}], "direction":"Leste"},
	"sul_oeste_1": {"id":"sul_oeste_1", "region":"Sul", "name":"Oeste 1", "biome":"Mata Atlântica", "enemies":{"Lixo":7,"Poluentes":6,"Desmatamento":10}, "dry":15, "fog":5, "water_rows":[], "plants":["brisinha","azedinha"], "points":500, "rows":5, "cols":9, "rewards":[{"type":"plant","id":"azedinha"}], "direction":"Oeste"},
	"sul_sul_1": {"id":"sul_sul_1", "region":"Sul", "name":"Sul 1", "biome":"Pampas", "enemies":{"Lixo":10,"Poluentes":6,"Desmatamento":15}, "dry":0, "fog":0, "water_rows":[], "plants":["troncoMaluco"], "points":1500, "rows":5, "cols":9, "rewards":[{"type":"plant","id":"troncoMaluco"}], "direction":"Sul"},
	"sul_norte_1": {"id":"sul_norte_1", "region":"Sul", "name":"Norte 1", "biome":"Mata Atlântica", "enemies":{"Lixo":16,"Poluentes":10,"Desmatamento":10}, "dry":0, "fog":3, "water_rows":[], "plants":[], "points":500, "rows":5, "cols":9, "rewards":[{"type":"level","id":"sul_centro"},{"type":"level","id":"sudeste_sul_1"}], "direction":"Norte"},

	"nordeste_centro": {"id":"nordeste_centro", "region":"Nordeste", "name":"Centro", "biome":"Caatinga", "enemies":{"Lixo":5,"Poluentes":12,"Desmatamento":15}, "dry":20, "fog":0, "water_rows":[], "plants":["gotaAgua"], "points":500, "rows":5, "cols":9, "rewards":[{"type":"level","id":"nordeste_leste_1"},{"type":"level","id":"nordeste_oeste_1"},{"type":"level","id":"nordeste_norte_1"},{"type":"level","id":"nordeste_sul_1"}], "direction":"Centro"},
	"nordeste_leste_1": {"id":"nordeste_leste_1", "region":"Nordeste", "name":"Leste 1", "biome":"Mata Atlântica", "enemies":{"Lixo":5,"Poluentes":0,"Desmatamento":30}, "dry":10, "fog":0, "water_rows":[], "plants":["blob"], "points":1000, "rows":5, "cols":9, "rewards":[{"type":"plant","id":"blob"}], "direction":"Leste"},
	"nordeste_oeste_1": {"id":"nordeste_oeste_1", "region":"Nordeste", "name":"Oeste 1", "biome":"Caatinga", "enemies":{"Lixo":7,"Poluentes":10,"Desmatamento":10}, "dry":15, "fog":0, "water_rows":[], "plants":["gotaAgua"], "points":500, "rows":5, "cols":9, "rewards":[{"type":"level","id":"norte_oeste_1"},{"type":"level","id":"nordeste_centro"}], "direction":"Oeste"},
	"nordeste_sul_1": {"id":"nordeste_sul_1", "region":"Nordeste", "name":"Sul 1", "biome":"Caatinga", "enemies":{"Lixo":7,"Poluentes":10,"Desmatamento":10}, "dry":15, "fog":0, "water_rows":[], "plants":["gotaAgua"], "points":500, "rows":5, "cols":9, "rewards":[{"type":"level","id":"sudeste_norte_1"},{"type":"level","id":"nordeste_centro"}], "direction":"Sul"},
	"nordeste_norte_1": {"id":"nordeste_norte_1", "region":"Nordeste", "name":"Norte 1", "biome":"Caatinga", "enemies":{"Lixo":10,"Poluentes":10,"Desmatamento":10}, "dry":20, "fog":3, "water_rows":[], "plants":["gotaAgua","cactuaceiro"], "points":500, "rows":5, "cols":9, "rewards":[{"type":"plant","id":"cactuaceiro"}], "direction":"Norte"},

	"norte_centro": {"id":"norte_centro", "region":"Norte", "name":"Centro", "biome":"Amazônia", "enemies":{"Lixo":10,"Poluentes":12,"Desmatamento":15}, "dry":0, "fog":0, "water_rows":[3,4], "plants":["pato"], "points":500, "rows":6, "cols":9, "rewards":[{"type":"level","id":"norte_leste_1"},{"type":"level","id":"norte_oeste_1"},{"type":"level","id":"norte_norte_1"},{"type":"level","id":"norte_sul_1"}], "direction":"Centro"},
	"norte_leste_1": {"id":"norte_leste_1", "region":"Norte", "name":"Leste 1", "biome":"Amazônia", "enemies":{"Lixo":10,"Poluentes":12,"Desmatamento":15}, "dry":0, "fog":0, "water_rows":[3,4], "plants":["pato"], "points":500, "rows":6, "cols":9, "rewards":[{"type":"level","id":"nordeste_oeste_1"},{"type":"level","id":"norte_centro"}], "direction":"Leste"},
	"norte_oeste_1": {"id":"norte_oeste_1", "region":"Norte", "name":"Oeste 1", "biome":"Amazônia", "enemies":{"Lixo":10,"Poluentes":12,"Desmatamento":15}, "dry":0, "fog":0, "water_rows":[3,4], "plants":["pato","seringueira"], "points":500, "rows":6, "cols":9, "rewards":[{"type":"plant","id":"seringueira"}], "direction":"Oeste"},
	"norte_sul_1": {"id":"norte_sul_1", "region":"Norte", "name":"Sul 1", "biome":"Amazônia", "enemies":{"Lixo":10,"Poluentes":12,"Desmatamento":15}, "dry":0, "fog":0, "water_rows":[3,4], "plants":["pato"], "points":500, "rows":6, "cols":9, "rewards":[{"type":"level","id":"centro_oeste_norte_1"},{"type":"level","id":"norte_centro"}], "direction":"Sul"},
	"norte_norte_1": {"id":"norte_norte_1", "region":"Norte", "name":"Norte 1", "biome":"Cerrado", "enemies":{"Lixo":15,"Poluentes":10,"Desmatamento":18}, "dry":0, "fog":0, "water_rows":[], "plants":[], "points":500, "rows":5, "cols":9, "rewards":[], "direction":"Norte"},
}

const MAP_LAYOUT := {
	# Coordenadas adaptadas do mapa de referência image50.png, reduzidas para
	# caber na área esquerda da janela 1152 × 648.
	# center/north/west/east/south são centros dos marcadores.
	# Para cada região deslocada, os marcadores receberam o mesmo delta de shape_pos.
	"Norte": {"shape_pos":Vector2(132, 32), "shape_size":Vector2(402, 272), "center":Vector2(345, 165), "north":Vector2(324, 47), "west":Vector2(167, 184), "east":Vector2(489, 179), "south":Vector2(389, 217)},
	"Nordeste": {"shape_pos":Vector2(560, 140), "shape_size":Vector2(196, 250), "center":Vector2(660, 254), "north":Vector2(680, 169), "west":Vector2(580, 211), "east":Vector2(747, 254), "south":Vector2(647, 324)},
	"Centro-Oeste": {"shape_pos":Vector2(339, 247), "shape_size":Vector2(222, 243), "center":Vector2(447, 360), "north":Vector2(447, 280), "west":Vector2(367, 326), "east":Vector2(508, 385), "south":Vector2(430, 466)},
	"Sudeste": {"shape_pos":Vector2(477, 360), "shape_size":Vector2(166, 144), "center":Vector2(585, 437), "north":Vector2(606, 366), "west":Vector2(541, 412), "east":Vector2(639, 442), "south":Vector2(518, 479)},
	"Sul": {"shape_pos":Vector2(400, 508), "shape_size":Vector2(133, 178), "center":Vector2(485, 595), "north":Vector2(499, 543), "west":Vector2(458, 578), "east":Vector2(513, 611), "south":Vector2(446, 636)},
}

func plant_data(plant_id: String) -> Dictionary:
	return PLANTS.get(plant_id, {})

func level_data(level_id: String) -> Dictionary:
	return LEVELS.get(level_id, {})
