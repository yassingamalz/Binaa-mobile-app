# Pictures of the new topics (AR-039, AR-040)

The games already play with vector drawings. These pictures replace them; games, texts and answers stay as they are. The hen (`birds/hen.webp`) is one picture for both lists.

## Pictures for BK-138 and BK-139 (40 files, replace the drawings)

Style: block B of design/asset-style.md, same family as content/shared/images/animals/*.webp. One subject, centred, transparent background, 1024 px, 8–10 % padding, no text. WebP at the size of the existing files.

How to replace one: put the file at the path and, in every set of the last column, change the `visual` of the item to `{"kind": "image", "image": "<path without content/>"}`. Item ids, tags, texts and games stay as they are; raise the version of the set and run the content tools (a set in CS-*.json must stay below 50 KB; pictures make it smaller).

Replace all animals and birds of CS-NATURE_BIRDS-01 that have the tag `animal_or_bird` in one go: drawings and pictures side by side would give the answer away. After that, change the test "birds or animals: only drawings" in apps/binaa_app/test/bk138_nature_test.dart (all of one kind).

| File | Item id | English subject | Content sets |
| --- | --- | --- | --- |
| content/shared/images/animals/sheep.webp | animal_sheep | a fluffy white sheep with a beige face, standing, side three-quarter view | CS-NATURE-01, CS-NATURE_HOMES-01, CS-NATURE_BIRDS-01 |
| content/shared/images/animals/tiger.webp | animal_tiger | a friendly orange tiger with dark stripes, sitting | CS-NATURE-01, CS-NATURE_HOMES-01, CS-NATURE_BIRDS-01 |
| content/shared/images/animals/wolf.webp | animal_wolf | a grey wolf with pointed ears, a long snout and a bushy tail, sitting, calm and not scary, clearly not a dog or a cat | CS-NATURE-01, CS-NATURE_HOMES-01, CS-NATURE_BIRDS-01 |
| content/shared/images/animals/crocodile.webp | animal_crocodile | a green crocodile with a long snout, small teeth and a long tail, side three-quarter view, friendly | CS-NATURE-01 |
| content/shared/images/animals/polar_bear.webp | animal_polar_bear | a white polar bear with small round ears, sitting | CS-NATURE_HOMES-01 |
| content/shared/images/animals/shark.webp | animal_shark | a blue shark with a white belly and a back fin, side view, friendly smile | CS-NATURE_HOMES-01 |
| content/shared/images/animals/giraffe.webp | animal_giraffe | a yellow giraffe with brown spots, a long neck and small horns, standing | CS-NATURE-01, CS-NATURE_BIRDS-01 |
| content/shared/images/birds/pigeon.webp | bird_pigeon | a grey domestic pigeon with a green and purple shiny neck and pink feet, standing, side view | CS-NATURE-01, CS-NATURE_BIRDS-01 |
| content/shared/images/birds/hen.webp | bird_hen | a light brown hen with a red comb and wattle, standing, side view | CS-NATURE_HOMES-01, CS-NATURE_BIRDS-01 |
| content/shared/images/birds/duck.webp | bird_duck | a yellow duck with a flat orange beak, floating on a small patch of water | CS-NATURE_BIRDS-01 |
| content/shared/images/birds/goose.webp | bird_goose | a white farm goose with an orange beak and a long neck, floating on a small patch of water | CS-NATURE_BIRDS-01 |
| content/shared/images/birds/penguin.webp | bird_penguin | a dark blue and white penguin with orange feet, standing, front view | CS-NATURE_BIRDS-01 |
| content/shared/images/birds/pelican.webp | bird_pelican | a white pelican with a very large orange beak and a throat pouch, standing, side view | CS-NATURE_BIRDS-01 |
| content/shared/images/birds/owl.webp | bird_owl | a brown owl with big round yellow eyes, sitting on a branch, front view | CS-NATURE_BIRDS-01 |
| content/shared/images/birds/falcon.webp | bird_falcon | a brown and cream falcon with a hooked beak, sitting on a branch, side three-quarter view | CS-NATURE-01, CS-NATURE_HOMES-01, CS-NATURE_BIRDS-01 |
| content/shared/images/birds/hoopoe.webp | bird_hoopoe | a hoopoe: sandy orange body, open crest with black tips, long thin curved beak, black and white wings, side view | CS-NATURE_BIRDS-01 |
| content/shared/images/birds/parrot.webp | bird_parrot | a green parrot with a red head, a dark hooked beak and a long blue and yellow tail, sitting on a branch | CS-NATURE_BIRDS-01 |
| content/shared/images/food/meat.webp | food_meat | a piece of meat on a bone, plain food, no animal | CS-NATURE-01, CS-NATURE_BIRDS-01 |
| content/shared/images/food/fish.webp | food_fish | one whole fish served on a plate with a slice of lemon, clearly food (no face, no smile) | CS-NATURE-01, CS-NATURE_BIRDS-01 |
| content/shared/images/food/bone.webp | food_bone | one clean cream-coloured dog bone | CS-NATURE-01 |
| content/shared/images/food/seeds.webp | food_seeds | a small blue bowl full of bird seeds, a few seeds beside it | CS-NATURE-01, CS-NATURE_BIRDS-01 |
| content/shared/images/food/grass.webp | food_grass | a clump of fresh green grass | CS-NATURE-01 |
| content/shared/images/food/leaves.webp | food_leaves | one twig with five green tree leaves | CS-NATURE-01 |
| content/shared/images/places/kennel.webp | home_kennel | a small wooden dog kennel with a red roof and an arched door, empty | CS-NATURE_HOMES-01 |
| content/shared/images/places/nest.webp | home_nest | a bird nest of twigs on a branch with three light blue eggs | CS-NATURE_HOMES-01 |
| content/shared/images/places/barn.webp | home_barn | a red farm barn with a brown roof, big doors and a hay bale, no animals | CS-NATURE_HOMES-01 |
| content/shared/images/places/fishbowl.webp | home_fishbowl | a round glass fish bowl with water, two green plants and pebbles, empty (no fish) | CS-NATURE_HOMES-01 |
| content/shared/images/places/jungle.webp | home_jungle | a small rounded landscape tile: green forest with three trees and bushes, no animals | CS-NATURE_HOMES-01 |
| content/shared/images/places/sea.webp | home_sea | a small rounded landscape tile: under the sea with sand, seaweed, coral and bubbles, no animals | CS-NATURE_HOMES-01 |
| content/shared/images/places/ice.webp | home_ice | a small rounded landscape tile: polar landscape with white ice floes on blue water and snowy hills, no animals | CS-NATURE_HOMES-01 |
| content/shared/images/places/mountain.webp | home_mountain | a small rounded landscape tile: a high rocky mountain with a nest on a cliff ledge, no animals | CS-NATURE_HOMES-01 |
| content/shared/images/animal_parts/part_trunk.webp | part_trunk | only an elephant's trunk, grey-blue, curled up at the end, no elephant | CS-NATURE-01 |
| content/shared/images/animal_parts/part_long_ears.webp | part_long_ears | only the top of a white rabbit's head with two long ears, pink inside, no face | CS-NATURE-01 |
| content/shared/images/animal_parts/part_shell.webp | part_shell | only a turtle shell, brown and orange plates, no turtle | CS-NATURE-01 |
| content/shared/images/animal_parts/part_fins.webp | part_fins | only the orange tail fin of a fish, no fish | CS-NATURE-01 |
| content/shared/images/animal_parts/part_wings.webp | part_wings | only four butterfly wings, magenta and purple, no butterfly body | CS-NATURE-01 |
| content/shared/images/animal_parts/beak_falcon.webp | beak_falcon | close-up of a hooked bird beak on a plain pale grey round head with one eye | CS-NATURE_BIRDS-01 |
| content/shared/images/animal_parts/beak_duck.webp | beak_duck | close-up of a flat orange duck beak on a plain pale grey round head with one eye | CS-NATURE_BIRDS-01 |
| content/shared/images/animal_parts/beak_pelican.webp | beak_pelican | close-up of a very long orange beak with a throat pouch on a plain pale grey round head with one eye | CS-NATURE_BIRDS-01 |
| content/shared/images/animal_parts/beak_hoopoe.webp | beak_hoopoe | close-up of a long thin dark curved beak on a plain pale grey round head with one eye, no crest | CS-NATURE_BIRDS-01 |

Not to replace: everything in CS-NATURE_PARTS-01 (cat, elephant, bird and hen that are put together, the pictures with one part in colour, loose wing/trunk/ears/feather). These games need drawings made of parts.


## Missing pictures, BK-140 – BK-142 (now vector drawings)

Family per design/asset-style.md: B (soft 3D object) for things, A (2D illustration) for places and relations. No text in any picture; transparent background except square tiles.

| Final file | Item id | Content sets | Family | English subject |
| --- | --- | --- | --- | --- |
| content/shared/images/vehicles/truck.webp | vehicle_truck | CS-TRANSPORT-01 | B | a small friendly lorry with a green cargo box, side view, no face |
| content/shared/images/vehicles/metro.webp | vehicle_metro | CS-TRANSPORT-01 | B | a modern underground metro train carriage, blue and white, side view |
| content/shared/images/vehicles/ship.webp | vehicle_ship | CS-TRANSPORT-01 | B | a passenger ship with a funnel and round windows, side view |
| content/shared/images/vehicles/submarine.webp | vehicle_submarine | CS-TRANSPORT-01 | B | a yellow submarine with a periscope and round windows, side view |
| content/shared/images/vehicles/helicopter.webp | vehicle_helicopter | CS-TRANSPORT-01 | B | a blue helicopter with large rotor blades, side view |
| content/shared/images/vehicles/balloon.webp | vehicle_balloon | CS-TRANSPORT-01 | B | a hot-air balloon with purple, magenta and yellow stripes and a basket |
| content/shared/images/places/road.webp | place_road | CS-TRANSPORT-01 | A | an empty road with a dashed line between green verges, square tile, no vehicles |
| content/shared/images/places/rails.webp | place_rails | CS-TRANSPORT-01 | A | an empty railway track with sleepers between green verges, square tile, no train |
| content/shared/images/places/water.webp | place_water | CS-TRANSPORT-01 | A | calm blue sea with gentle waves, square tile, no boats |
| content/shared/images/places/sky.webp | place_sky | CS-TRANSPORT-01 | A | blue sky with soft clouds and a sun, square tile, no birds or aircraft |
| content/shared/images/parts/sail.webp | part_sail | CS-TRANSPORT-01 | B | only the white sail and mast of a sailing boat, without the boat |
| content/shared/images/parts/wing.webp | part_wing | CS-TRANSPORT-01 | B | only one wing of an aeroplane with its engine and a piece of the body with windows |
| content/shared/images/parts/steering_wheel.webp | part_steering_wheel | CS-TRANSPORT-01 | B | only the steering wheel of a car, front view |
| content/shared/images/parts/car_door.webp | part_car_door | CS-TRANSPORT-01 | B | only one door of a car with its window and handle |
| content/shared/images/parts/plane_tail.webp | part_plane_tail | CS-TRANSPORT-01 | B | only the tail of an aeroplane with its fin and a piece of the body |
| content/shared/images/parts/anchor.webp | part_anchor | CS-TRANSPORT-01 | B | only the anchor of a boat |
| content/shared/images/birds/hen.webp | bird_hen | CS-RELATIONS-01 | B | a friendly light-brown hen standing, side view, full body |
| content/shared/images/food/honey.webp | food_honey | CS-RELATIONS-01 | B | a glass jar of golden honey with a plain label showing a honeycomb, no text |
| content/shared/images/animals/bee.webp | source_bee | CS-RELATIONS-01 | B | a friendly honey bee with rounded stripes and wings, side view |
| content/shared/images/places/apple_tree.webp | source_tree | CS-RELATIONS-01 | A | a round green tree with red apples on it |
| content/shared/images/household/charger.webp | thing_charger | CS-RELATIONS-01 | B | a white mobile phone charger with its cable and small connector |
| content/shared/images/household/mobile.webp | thing_mobile | CS-RELATIONS-01 | B | a modern mobile phone, front view, plain coloured app squares, no logos, no text |
| content/shared/images/household/remote.webp | thing_remote | CS-RELATIONS-01 | B | a dark television remote control with round buttons, no letters or numbers |
| content/shared/images/household/tv.webp | thing_tv | CS-RELATIONS-01, CS-HOME-01 | B | a flat television on a stand showing a simple landscape |
| content/shared/images/household/pen.webp | thing_pen | CS-RELATIONS-01 | B | a blue pen with a magenta cap, diagonal |
| content/shared/images/household/notebook.webp | thing_notebook | CS-RELATIONS-01 | B | a closed green spiral notebook with a blank label |
| content/shared/images/household/toothpaste.webp | thing_toothpaste | CS-RELATIONS-01, CS-HOME-01 | B | a standing tube of toothpaste with a tooth picture, no text |
| content/shared/images/household/pillow.webp | thing_pillow | CS-RELATIONS-01, CS-HOME-01, CS-HOME-02 | B | a soft light-blue bed pillow |
| content/shared/images/household/broom.webp | thing_broom | CS-RELATIONS-01, CS-HOME-01, CS-HOME-02 | B | a floor broom with a long wooden handle and yellow bristles |
| content/shared/images/household/dustpan.webp | thing_dustpan | CS-RELATIONS-01 | B | a green hand dustpan with a little dust on it, without a brush |
| content/shared/images/household/fridge.webp | home_fridge | CS-HOME-01, CS-HOME-02 | B | a light-blue two-door fridge, closed, front view |
| content/shared/images/household/cooker.webp | home_cooker | CS-HOME-01 | B | a household gas cooker with oven, as in an Egyptian kitchen, closed, no flame |
| content/shared/images/household/pot.webp | home_pot | CS-HOME-01, CS-HOME-02 | B | a blue cooking pot with two handles and a lid |
| content/shared/images/household/plate.webp | home_plate | CS-HOME-01, CS-HOME-02 | B | an empty round white plate with a blue rim, seen from above |
| content/shared/images/household/wardrobe.webp | home_wardrobe | CS-HOME-01 | B | a wooden two-door wardrobe, closed, front view |
| content/shared/images/household/bathtub.webp | home_bathtub | CS-HOME-01 | B | a white bathtub with foam and a small yellow rubber duck, nobody in it |
| content/shared/images/household/washbasin.webp | home_washbasin | CS-HOME-01 | B | a white bathroom washbasin with a tap |
| content/shared/images/household/soap.webp | home_soap | CS-HOME-01, CS-HOME-02 | B | a pink bar of soap in a blue dish with some bubbles |
| content/shared/images/household/shampoo.webp | home_shampoo | CS-HOME-01, CS-HOME-02 | B | a green shampoo bottle, label with a picture of hair, no text |
| content/shared/images/household/towel.webp | home_towel | CS-HOME-01, CS-HOME-02 | B | an orange towel hanging on a rail |
| content/shared/images/household/comb.webp | home_comb | CS-HOME-01, CS-HOME-02 | B | a purple hair comb |
| content/shared/images/household/sofa.webp | home_sofa | CS-HOME-01, CS-HOME-02 | B | a purple two-seat sofa with cushions, front view |
| content/shared/images/household/washing_machine.webp | home_washing_machine | CS-HOME-01 | B | a front-loading washing machine with clothes behind the round door |
| content/shared/images/household/fan.webp | home_fan | CS-HOME-01 | B | a standing electric fan with blue blades and a guard |
| content/shared/images/household/iron.webp | home_iron | CS-HOME-01, CS-HOME-02 | B | a magenta clothes iron standing safely, not in use |
| content/shared/images/household/key.webp | home_key | CS-HOME-01, CS-HOME-02 | B | a golden door key |
| content/shared/images/relations/dirty_hand.webp | for_dirty_hands | CS-HOME-02 | A | an open child's hand with mud spots |
| content/shared/images/relations/soup.webp | for_soup | CS-HOME-02 | A | a bowl of warm orange soup with light steam, no spoon |
| content/shared/images/places/kitchen.webp | room_kitchen | CS-HOME-01 | A | a tidy Egyptian home kitchen with cupboards, cooker and sink, square tile, nobody |
| content/shared/images/places/bathroom.webp | room_bathroom | CS-HOME-01 | A | a tidy bathroom with washbasin, mirror and bathtub, no toilet, square tile, nobody |
| content/shared/images/places/bedroom.webp | room_bedroom | CS-HOME-01 | A | a tidy child's bedroom with a bed and a window, square tile, nobody |
| content/shared/images/places/sign_electric.webp | sign_electric | CS-HOME-01 | A | a round yellow symbol with an electric plug and a lightning bolt, no text |
| content/shared/images/places/sign_not_electric.webp | sign_not_electric | CS-HOME-01 | A | a round light-blue symbol with a grey electric plug crossed by an orange line, no text |
| content/shared/images/household/door.webp | home_door | CS-HOME-02 | B | a closed wooden house door with a handle and a keyhole |
| content/shared/images/relations/teeth.webp | for_teeth | CS-HOME-02 | A | a smiling mouth with clean white teeth, close-up |
| content/shared/images/relations/messy_hair.webp | for_hair | CS-HOME-02 | A | a girl's smiling face with untidy brown hair |
| content/shared/images/relations/wet_hand.webp | for_wet_hands | CS-HOME-02 | A | an open child's hand with water drops |
| content/shared/images/relations/dirty_floor.webp | for_dirty_floor | CS-HOME-02 | A | a corner of a floor with dust and paper bits, no broom |
| content/shared/images/relations/dark_room.webp | for_dark_room | CS-HOME-02 | A | a calm dark bedroom at night with moonlight in the window, not frightening, no lamp |
| content/shared/images/relations/creased_shirt.webp | for_wrinkled_shirt | CS-HOME-02 | A | a yellow T-shirt with visible creases, no print |

Not in the table: build_car, build_sailboat, build_airplane stay drawings, because the child places their single parts. bird_hen is also in the CS-NATURE sets (same drawing): one picture for all.

When a picture replaces a drawing, change `visual` in every content set listed and raise its version.
