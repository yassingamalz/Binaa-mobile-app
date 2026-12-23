# The rule of each game, spoken (BK-146)

C82 of `docs/24-critica-indipendente.md`: every sorting and matching game said the same general sentence. Now each game asks its own question.

- 23 rules, 46 clips (Arabic and English). One Arabic clip for boy and girl: a question, without a command.
- 12 clips from `gemini-3.8-flash-tts`; then its daily limit was reached and `gemini-3.8-flash-lite-tts` made the other 34.
- Each clip was written down again by two listeners (`report.json`; `accepted` is the take in use). 4 Arabic clips are marked `DIFF` but accepted, almost always only another spelling of a word (in `instr_odd_food` one of two listeners heard "أكلة" for "أكل"): `instr_sort_electric`, `instr_sort_uses`, `instr_odd_food`, `instr_match_comes_from`. **To be heard by a person first**, together with the pronunciation of `instr_match_comes_from`.
- Egyptian wording [Suggestion], to be checked by a native speaker (D6, D18).
- Method: `../2026-12-22_question_voices/voices.py --plan voices.json`.

| Clip `instr_…` | Arabic (spoken) | English (spoken) |
| --- | --- | --- |
| sort_pet_predator | الحيوان ده أليف ولا مفترس؟ يلا نحطه في سلته! | Is this animal tame, or a predator? Let's put it in its basket! |
| sort_animal_lives | الحيوان ده بيعيش فين؟ يلا نحطه في مكانه! | Where does this animal live? Let's put it in its place! |
| sort_meat_plants | الحيوان ده بياكل لحمة ولا زرع؟ يلا نحطه في سلته! | Does this animal eat meat or plants? Let's put it in its basket! |
| sort_bird_food | الطائر ده بياكل إيه؟ يلا نحطه في سلته! | What does this bird eat? Let's put it in its basket! |
| sort_bird_swims | الطائر ده بيعوم ولا لأ؟ يلا نحطه في سلته! | Does this bird swim, or not? Let's put it in its basket! |
| sort_clothes_home | دي هدوم ولا حاجة من حاجات البيت؟ يلا نحطها في سلتها! | Is it clothes, or something for the home? Let's put it in its basket! |
| sort_electric | دي بتشتغل بالكهربا ولا من غير كهربا؟ يلا نحطها في سلتها! | Does it need electricity, or not? Let's put it in its basket! |
| sort_fruit_animal | دي فاكهة ولا حيوان؟ يلا نحط الصورة في سلتها! | Is it a fruit, or an animal? Let's put it in its basket! |
| sort_fruit_animal_vehicle | دي فاكهة، ولا حيوان، ولا مركبة؟ يلا نحط الصورة في سلتها! | Is it a fruit, an animal, or a vehicle? Let's put it in its basket! |
| sort_vehicle_part | الجزء ده بتاع أنهي مركبة؟ يلا نحطه معاها! | Which vehicle does this part belong to? Let's put them together! |
| sort_rooms | الحاجة دي مكانها في أنهي أوضة؟ يلا نحطها في مكانها! | Which room does this belong in? Let's put it in its place! |
| sort_transport | المركبة دي بتمشي فين؟ يلا نحطها في مكانها! | Where does this one travel? Let's put it in its place! |
| sort_uses | الحاجة دي للأكل، ولا للنضافة، ولا للراحة؟ يلا نحطها في سلتها! | Is it for eating, for washing, or for resting? Let's put it in its basket! |
| match_animal_eats | ده بياكل إيه؟ | What does it eat? |
| match_whose_food | الأكل ده بتاع مين؟ | Whose food is this? |
| match_animal_lives | ده بيعيش فين؟ | Where does it live? |
| match_whose_part | الجزء ده بتاع أنهي حيوان؟ | Which animal has this part? |
| match_whose_beak | المنقار ده بتاع أنهي طائر؟ | Which bird has this beak? |
| match_comes_from | ده بييجي منين؟ | Where does this come from? |
| match_used_with | ده بنستخدمه مع إيه؟ | What do we use this with? |
| match_what_for | ده بنستخدمه في إيه؟ | What do we use this for? |
| odd_food | فاكهة وأكل تاني: مين فيهم المختلف؟ | Fruit and other food: which one is different? |
| odd_bird_animal | طيور وحيوانات: مين فيهم المختلف؟ | Birds and animals: which one is different? |
