/*
 * Final Boss: finding the Field Stimpack a character is carrying. Stock medicine is only found directly in the
 * inventory; this one pack also works from a backpack (in the inventory or worn), never from the bank.
 */

#ifndef FBFIELDSTIMPACK_H_
#define FBFIELDSTIMPACK_H_

#include "server/zone/ZoneServer.h"
#include "server/zone/objects/creature/CreatureObject.h"
#include "server/zone/objects/tangible/pharmaceutical/StimPack.h"

inline Reference<StimPack*> fbCarriedFieldStimPack(CreatureObject* creature, uint64 itemID) {
	ZoneServer* zoneServer = creature->getZoneServer();

	if (zoneServer == nullptr || itemID == 0)
		return nullptr;

	ManagedReference<SceneObject*> item = zoneServer->getObject(itemID);

	if (item == nullptr || !item->isPharmaceuticalObject() || !item->isASubChildOf(creature))
		return nullptr;

	SceneObject* bank = creature->getSlottedObject("bank");

	if (bank != nullptr && item->isASubChildOf(bank))
		return nullptr;

	PharmaceuticalObject* pharma = cast<PharmaceuticalObject*>(item.get());

	if (!pharma->isStimPack() || !cast<StimPack*>(pharma)->isFieldStimPack())
		return nullptr;

	return cast<StimPack*>(pharma);
}

#endif // FBFIELDSTIMPACK_H_
