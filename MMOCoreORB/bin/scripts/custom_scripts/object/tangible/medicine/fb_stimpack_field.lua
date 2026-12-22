-- fb_stimpack_field.lua — Final Boss: the Field Stimpack (new characters' starter gear, Vex Renn, two city shops).
--
-- The stock starter stimpack (stimpack_sm_s1) asks healing_ability 5, so a character with no medical training cannot use
-- it. This is the same class A pack (power 100, 10 doses) with medicineUse 0, healing mind like the others (Phase 1.9).
-- Our own server path with the stock client look; items already bought carry this path, so never remove or rename it.
object_tangible_medicine_fb_stimpack_field = object_tangible_medicine_shared_stimpack_sm_s1:new {
	gameObjectType = 8236,
	-- the name lives on the template so the starter item (given by C++) carries it too
	customName = "Field Stimpack",
	templateType = STIMPACK,
	useCount = 10,
	medicineUse = 0,
	effectiveness = 100,
	medicineClass = STIM_A,
	attributes = {0, 3, 6},
}

ObjectTemplates:addTemplate(object_tangible_medicine_fb_stimpack_field, "object/tangible/medicine/fb_stimpack_field.iff")
