/*
				Copyright <SWGEmu>
		See file COPYING for copying conditions.*/

#ifndef INVITECOMMAND_H_
#define INVITECOMMAND_H_


#include "server/zone/objects/scene/SceneObject.h"
#include "server/zone/objects/creature/CreatureObject.h"
#include "server/zone/managers/group/GroupManager.h"
#include "server/zone/ZoneServer.h"

class InviteCommand : public QueueCommand {
public:

	InviteCommand(const String& name, ZoneProcessServer* server) : QueueCommand(name, server) {
	}

	int doQueueCommand(CreatureObject* creature, const uint64& target, const UnicodeString& arguments) const {
		if (!checkStateMask(creature))
			return INVALIDSTATE;

		if (!checkInvalidLocomotions(creature))
			return INVALIDLOCOMOTION;

		auto ghost = creature->getPlayerObject();
		bool godMode = false;

		if (ghost != nullptr && ghost->isPrivileged()) {
			godMode = true;
		}

		auto zoneServer = server->getZoneServer();

		if (zoneServer == nullptr)
			return GENERALERROR;

		auto object = zoneServer->getObject(target);

		bool galaxyWide = ConfigManager::instance()->getBool("Core3.PlayerManager.GalaxyWideGrouping", false);

		if (galaxyWide && (object == nullptr || (!object->isPlayerCreature() && !object->isShipObject()))) {
			StringTokenizer args(arguments.toString());
			String firstName;

			if (args.hasMoreTokens())
				args.getStringToken(firstName);

			if (zoneServer == nullptr)
				return GENERALERROR;

			auto playerMan = zoneServer->getPlayerManager();

			if (playerMan == nullptr)
				return GENERALERROR;

			object = playerMan->getPlayer(firstName);
		}

		auto groupManager = GroupManager::instance();

		if (object == nullptr || groupManager == nullptr)
			return GENERALERROR;

		// Final Boss (Chuck, 2026-11-04): /invite on your own pet (droid, creature, hireling) groups it — the group manager has
		// always seated an owner's pet (GroupManager::playerIsInvitingOwnPet), this command just never let a pet through
		if (object->isCreatureObject() && object->asCreatureObject()->isPet() && object->asCreatureObject()->getCreatureLinkID() != 0 && object->asCreatureObject()->getCreatureLinkID() == creature->getObjectID()) {
			creature->info(true) << "invite: own pet " << object->getObjectID() << " grouped";
			groupManager->inviteToGroup(creature, object->asCreatureObject());
			return SUCCESS;
		}

		if (!object->isPlayerCreature() && !object->isShipObject()) {
			creature->info(true) << "invite: target " << object->getObjectID() << " refused (pet=" << (object->isCreatureObject() && object->asCreatureObject()->isPet()) << " link=" << (object->isCreatureObject() ? object->asCreatureObject()->getCreatureLinkID() : 0) << ")";
			return GENERALERROR;
		}

		CreatureObject* player = nullptr;

		if (object->isShipObject()) {
			auto ship = object->asShipObject();

			if (ship != nullptr) {
				player = ship->getOwner().get();
			}
		} else {
			player = object->asCreatureObject();
		}

		if (player == nullptr)
			return GENERALERROR;

		auto invitedGhost = player->getPlayerObject();

		if (invitedGhost == nullptr)
			return GENERALERROR;

		// Cannot be invite by a player that they ignore, does not apply to privileged players
		if (!godMode && invitedGhost->isIgnoring(creature->getFirstName()))
			return GENERALERROR;

		groupManager->inviteToGroup(creature, player);

		return SUCCESS;
	}

};

#endif //INVITECOMMAND_H_
