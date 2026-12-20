# Catálogo de fauna e monstros

O primeiro habitat é o principal. A escala é uma meta do gerador em relação à altura de referência do player01. A projeção, a direção e a postura alteram a caixa visível.
Os valores são de adultos. Filhotes não dão experiência. O Slime verde dos marcadores usa a vida, o dano, o gel, o cristal e a experiência históricos da cena e do GameConfig. A ficha de arte dele não substitui esses atributos.
Apenas o cavalo adulto aceita domesticação e montaria. Os valores de balanceamento ainda precisam de revisão em jogo.

| Nome | ID | Habitats | Escala | Vida | Ataque | XP | Captura | Carne | Extra | Presas |
|---|---|---|---:|---:|---:|---:|---|---|---|---|
| Coelho-do-Campo | `rabbit_field` | Planícies, Floresta temperada, Pinheiros, Seca | 18% | 14 | 0 | 2 | sim | Carne de Coelho | — | — |
| Ovelha | `sheep` | Planícies, Floresta densa | 43% | 42 | 0 | 4 | sim | Carne de Ovelha | raw_hide | — |
| Cavalo | `horse` | Planícies | 100% | 110 | 0 | 8 | sim | Carne de Cavalo | raw_hide | — |
| Vaca | `cattle` | Planícies | 75% | 115 | 9 | 9 | sim | Carne Bovina | raw_hide | — |
| Cervo | `deer` | Floresta temperada, Floresta densa, Floresta tropical | 85% | 60 | 0 | 8 | sim | Carne de Cervo | raw_hide | — |
| Raposa-Vermelha | `red_fox` | Floresta temperada | 32% | 32 | 9 | 9 | não | Carne de Raposa | — | Coelho-do-Campo, Esquilo, Lebre-da-Floresta, Marmota, Faisão |
| Javali | `wild_boar` | Floresta temperada, Floresta densa, Floresta tropical | 50% | 82 | 14 | 15 | não | Carne de Javali | raw_hide | — |
| Esquilo | `squirrel` | Floresta temperada, Floresta densa, Pinheiros | 12% | 10 | 0 | 2 | não | Carne de Esquilo | — | — |
| Lobo-Cinzento | `gray_wolf` | Floresta densa | 48% | 75 | 16 | 20 | não | Carne de Lobo | — | Coelho-do-Campo, Ovelha, Cervo, Javali, Lebre-da-Floresta, Caribu |
| Urso-Pardo | `brown_bear` | Floresta densa | 90% | 190 | 32 | 45 | não | Carne de Urso-Pardo | raw_hide | Coelho-do-Campo, Ovelha, Cervo, Javali, Marmota |
| Alce | `moose` | Floresta densa | 115% | 150 | 19 | 22 | não | Carne de Alce | raw_hide | — |
| Texugo | `badger` | Floresta densa | 28% | 30 | 7 | 6 | não | Carne de Texugo | — | Esquilo |
| Onça-Pintada | `jaguar` | Floresta tropical | 55% | 125 | 22 | 35 | não | Carne de Onça | — | Cervo, Javali, Macaco, Anta |
| Macaco | `jungle_monkey` | Floresta tropical | 35% | 28 | 0 | 5 | não | Carne de Macaco | — | — |
| Anta | `tapir` | Floresta tropical | 63% | 80 | 0 | 10 | não | Carne de Anta | — | — |
| Serpente Tropical | `tropical_snake` | Floresta tropical | 21% | 27 | 11 | 10 | não | Carne de Serpente | — | Coelho-do-Campo, Esquilo, Lagarto-do-Sol |
| Lince | `lynx` | Pinheiros | 44% | 53 | 13 | 17 | não | Carne de Lince | — | Coelho-do-Campo, Esquilo, Lebre-da-Floresta |
| Caribu | `caribou` | Pinheiros | 95% | 90 | 0 | 12 | não | Carne de Caribu | raw_hide | — |
| Lebre-da-Floresta | `forest_hare` | Pinheiros | 22% | 17 | 0 | 3 | não | Carne de Lebre | — | — |
| Raposa-Ártica | `arctic_fox` | Neve | 33% | 30 | 8 | 9 | não | Carne de Raposa-Ártica | — | Lebre-Ártica |
| Urso-Polar | `polar_bear` | Neve | 98% | 230 | 38 | 55 | não | Carne de Urso-Polar | raw_hide | Raposa-Ártica, Lebre-Ártica |
| Lebre-Ártica | `arctic_hare` | Neve | 23% | 18 | 0 | 3 | não | Carne de Lebre-Ártica | — | — |
| Coiote | `coyote` | Seca | 42% | 55 | 13 | 15 | não | Carne de Coiote | — | Coelho-do-Campo, Tatu, Lagarto-do-Sol |
| Tatu | `armadillo` | Seca | 25% | 40 | 0 | 5 | não | Carne de Tatu | — | — |
| Lagarto-do-Sol | `sun_lizard` | Seca, Terras rochosas | 15% | 13 | 0 | 3 | não | Carne de Lagarto | — | — |
| Cabra-Montês | `mountain_goat` | Montanhas | 45% | 49 | 0 | 7 | sim | Carne de Cabra | raw_hide | — |
| Águia | `mountain_eagle` | Montanhas | 38% | 34 | 10 | 12 | não | Carne de Águia | — | Coelho-do-Campo, Esquilo, Marmota, Lagarto-do-Sol |
| Carneiro-Selvagem | `wild_ram` | Montanhas | 52% | 70 | 12 | 14 | sim | Carne de Carneiro | raw_hide | — |
| Marmota | `marmot` | Terras rochosas, Montanhas | 24% | 25 | 0 | 4 | não | Carne de Marmota | — | — |
| Escorpião | `rock_scorpion` | Terras rochosas | 16% | 20 | 8 | 6 | não | Carne de Escorpião | — | Lagarto-do-Sol |
| Pavão | `peacock` | Bosque colorido | 48% | 32 | 0 | 6 | não | Carne de Pavão | — | — |
| Cervo-Dourado | `golden_deer` | Bosque colorido | 90% | 95 | 0 | 15 | não | Carne de Cervo-Dourado | — | — |
| Guaxinim | `raccoon` | Cerejeiras | 30% | 28 | 0 | 5 | não | Carne de Guaxinim | — | — |
| Faisão | `pheasant` | Cerejeiras | 34% | 23 | 0 | 4 | não | Carne de Faisão | — | — |
| Morcego | `cave_bat` | Cavernas | 20% | 15 | 0 | 3 | não | Carne de Morcego | — | — |
| Salamandra-Cega | `blind_salamander` | Cavernas | 18% | 16 | 0 | 3 | não | Carne de Salamandra | — | — |
| Slime Verde | `green_slime` | Planícies | 36% | 35 | 6 | 20 | não | Carne Gelatinosa Verde | — | — |
| Devora-Campos | `field_maw` | Planícies | 68% | 98 | 17 | 26 | não | Carne de Devora-Campos | — | Coelho-do-Campo, Ovelha |
| Espinheiro Errante | `thorn_walker` | Floresta temperada | 111% | 130 | 21 | 34 | não | Polpa de Espinheiro | — | Coelho-do-Campo, Esquilo |
| Devorador Ancestral | `ancient_devourer` | Floresta densa | 300% | 1250 | 55 | 350 | não | Carne Ancestral | — | Coelho-do-Campo, Ovelha, Cervo, Esquilo, Texugo, Lebre-da-Floresta |
| Musgófago | `moss_eater` | Floresta densa | 59% | 118 | 16 | 25 | não | Carne Musgosa | — | — |
| Mandíbula Selvagem | `jungle_jaws` | Floresta tropical | 80% | 160 | 23 | 41 | não | Carne de Mandíbula Selvagem | — | Macaco, Anta, Serpente Tropical |
| Cipó Vivo | `living_vine` | Floresta tropical | 60% | 80 | 14 | 24 | não | Polpa de Cipó Vivo | — | Macaco |
| Vigia dos Pinheiros | `pine_watcher` | Pinheiros | 145% | 151 | 24 | 47 | não | Carne do Vigia | — | Lebre-da-Floresta |
| Slime Glacial | `ice_slime` | Neve | 43% | 56 | 10 | 22 | não | Carne Gelatinosa Glacial | — | — |
| Colosso de Gelo | `ice_colossus` | Neve | 250% | 680 | 45 | 180 | não | Carne do Colosso de Gelo | — | — |
| Escavador Carmesim | `crimson_burrower` | Seca | 56% | 110 | 20 | 29 | não | Carne Carmesim | — | Tatu, Lagarto-do-Sol |
| Golem de Granito | `granite_golem` | Montanhas | 180% | 330 | 35 | 80 | não | Núcleo Carnoso de Granito | — | — |
| Quebra-Rochas | `rock_breaker` | Terras rochosas | 78% | 160 | 25 | 49 | não | Carne Mineralizada | — | Marmota |
| Guardião Prismático | `prism_guardian` | Bosque colorido | 130% | 240 | 29 | 68 | não | Carne Prismática | — | — |
| Espírito das Pétalas | `petal_spirit` | Cerejeiras | 78% | 74 | 13 | 28 | não | Essência Carnosa das Pétalas | — | — |
| Slime Abissal | `abyss_slime` | Cavernas | 42% | 61 | 11 | 25 | não | Carne Gelatinosa Abissal | — | — |
| Aracnídeo das Profundezas | `deep_spider` | Cavernas | 58% | 116 | 22 | 37 | não | Carne de Aracnídeo | — | Morcego, Salamandra-Cega |
| Devorador das Cavernas | `cave_devourer` | Cavernas | 90% | 217 | 32 | 61 | não | Carne do Devorador das Cavernas | — | Morcego, Salamandra-Cega |
