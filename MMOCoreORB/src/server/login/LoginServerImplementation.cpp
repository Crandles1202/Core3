/*
				Copyright <SWGEmu>
		See file COPYING for copying conditions.*/

#include "server/login/LoginServer.h"
#include "server/login/LoginClient.h"

#include "LoginProcessServerImplementation.h"

#include "LoginMessageProcessorTask.h"

#include "conf/ConfigManager.h"
#include "server/login/account/Account.h"
#include "server/login/account/AccountManager.h"

#include "LoginHandler.h"

#include "objects.h"
#include <ifaddrs.h>
#include <arpa/inet.h>
#include <sys/socket.h>
#include <net/if.h>
#include <unistd.h>
#include <cstring>

LoginServerImplementation::LoginServerImplementation(ConfigManager* configMan) :
		ManagedServiceImplementation(), Logger("LoginServer") {

	phandler = nullptr;

	datagramService = new DatagramServiceThread("LoginDatagramService");
	datagramService->setLogging(false);
	datagramService->setLockName("LoginServerLock");

	loginHandler = new LoginHandler();
	datagramService->setHandler(loginHandler);

	configManager = configMan;

	processor = nullptr;

	accountManager = nullptr;

	setLogging(false);
}

void LoginServerImplementation::initializeTransientMembers() {
	phandler = nullptr;

	processor = nullptr;

	ManagedObjectImplementation::initializeTransientMembers();
}

void LoginServerImplementation::initialize() {
	processor = new LoginProcessServerImplementation(_this.getReferenceUnsafeStaticCast());
	processor->initialize();

	phandler = new BasePacketHandler("LoginServer", loginHandler);
	phandler->setLogging(false);

	startManagers();

	//taskManager->setLogging(false);

	return;
}


void LoginServerImplementation::startManagers() {
	info("loading managers..");

	accountManager = new AccountManager(_this.getReferenceUnsafeStaticCast());
	accountManager->setAutoRegistrationEnabled(configManager->getAutoReg());
	accountManager->setRequiredVersion(configManager->getLoginRequiredVersion());
	accountManager->setDBSecret(configManager->getDBSecret());
}

void LoginServerImplementation::start(int p, int mconn) {
	loginHandler->setLoginSerrver(_this.getReferenceUnsafeStaticCast());

	datagramService->start(p, mconn);
}

void LoginServerImplementation::stop() {
	shutdown();

	datagramService->stop();
	datagramService = nullptr;
}

void LoginServerImplementation::shutdown() {
	stopManagers();
	loginHandler = nullptr;
	phandler = nullptr;
	processor = nullptr;

	printInfo();

	info("shut down complete", true);
}

void LoginServerImplementation::stopManagers() {
	accountManager = nullptr;
	configManager = nullptr;

	info("managers stopped", true);
}

LoginClient* LoginServerImplementation::createConnection(Socket* sock, SocketAddress& addr) {
	BaseClientProxy* session = new BaseClientProxy(sock, addr);

	session->setLoggingName("LoginClient " + session->getIPAddress());
	session->setLogging(false);

	session->init(datagramService);

	LoginClient* client = new LoginClient(session);

	info("client connected from \'" + session->getFullIPAddress() + "\'");

	return client;
}

void LoginServerImplementation::handleMessage(LoginClient* client, Packet* message) {
	if (phandler == nullptr)
		return;

	BaseClientProxy* session = cast<BaseClientProxy*>(client->getSession());

	try {
		if (session != nullptr && session->isAvailable())
			phandler->handlePacket(session, message);

	} catch (PacketIndexOutOfBoundsException& e) {
		System::out << e.getMessage();

		error("incorrect packet - " + message->toStringData());
	} catch (Exception& e) {
		error(e.getMessage());
	}
}

void LoginServerImplementation::processMessage(Message* message) {
	debug() << "processing message " << *message;

	Reference<Task*> task = new LoginMessageProcessorTask(message, processor->getPacketHandler());
	task->execute();
}

LoginClient* LoginServerImplementation::getLoginClient(ServiceClient* session) {
	return loginHandler->getClient(session);
}

bool LoginServerImplementation::handleError(ServiceClient* client, Exception& e) {
	BaseClientProxy* bclient = cast<BaseClientProxy*>(client);

	if (bclient != nullptr) {
		bclient->setError();

		bclient->disconnect();
	}

	return true;
}

void LoginServerImplementation::printInfo() {
	lock();

	info(true) << "MessageQueue - size = " << datagramService->getMessageQueue()->size();

	unlock();
}

LoginEnumCluster* LoginServerImplementation::getLoginEnumClusterMessage(Account* account) {
	auto galaxies = GalaxyList(account->getAccountID());
	uint32 galaxyCount = galaxies.size();

	auto msg = new LoginEnumCluster(galaxyCount);

	while (galaxies.next()) {
		msg->addGalaxy(galaxies.getID(), galaxies.getName());
	}

	msg->finish();

	return msg;
}

// Final Boss (Chuck, 2026-11-04): the galaxy row says 127.0.0.1 because Windows reaches WSL only there, but a laptop on the
// network has to be told the host's own address. Core3.Login.LanAddress: "auto" (the first non-loopback IPv4 of the host),
// an address, or "" (off). A client whose own address is loopback keeps the row's address.
static String fbLanAddress() {
	static String cached;
	static bool resolved = false;

	if (resolved)
		return cached;

	resolved = true;
	String conf = ConfigManager::instance()->getString("Core3.Login.LanAddress", "auto");

	if (conf != "auto") {
		cached = conf;
		return cached;
	}

	// the address the host would send from toward the outside: a UDP socket "connected" to a public address picks the
	// default route's interface and nothing is sent (WSL also carries 10.255.255.254 on its loopback device, so the
	// first non-loopback interface is not the answer)
	int fd = socket(AF_INET, SOCK_DGRAM, 0);

	if (fd >= 0) {
		struct sockaddr_in target;
		memset(&target, 0, sizeof(target));
		target.sin_family = AF_INET;
		target.sin_port = htons(53);
		inet_pton(AF_INET, "8.8.8.8", &target.sin_addr);

		struct sockaddr_in local;
		socklen_t len = sizeof(local);

		if (connect(fd, (struct sockaddr*) &target, sizeof(target)) == 0 && getsockname(fd, (struct sockaddr*) &local, &len) == 0) {
			char buf[INET_ADDRSTRLEN];
			inet_ntop(AF_INET, &local.sin_addr, buf, sizeof(buf));
			cached = buf;
		}

		close(fd);
	}

	if (!cached.isEmpty() && !cached.beginsWith("127."))
		return cached;

	cached = "";
	struct ifaddrs* list = nullptr;

	if (getifaddrs(&list) != 0)
		return cached;

	for (struct ifaddrs* ifa = list; ifa != nullptr; ifa = ifa->ifa_next) {
		if (ifa->ifa_addr == nullptr || ifa->ifa_addr->sa_family != AF_INET || (ifa->ifa_flags & IFF_LOOPBACK))
			continue;

		char buf[INET_ADDRSTRLEN];
		auto sin = (struct sockaddr_in*) ifa->ifa_addr;
		inet_ntop(AF_INET, &sin->sin_addr, buf, sizeof(buf));
		cached = buf;
		break;
	}

	freeifaddrs(list);
	return cached;
}

LoginClusterStatus* LoginServerImplementation::getLoginClusterStatusMessage(Account* account, const String& clientAddress) {
	auto galaxies = GalaxyList(account->getAccountID());
	uint32 galaxyCount = galaxies.size();

	auto msg = new LoginClusterStatus(galaxyCount);

	const bool remote = !(clientAddress.isEmpty() || clientAddress.beginsWith("127.") || clientAddress == "::1" || clientAddress == "null-session");
	const String lan = remote ? fbLanAddress() : String("");

	while (galaxies.next()) {
		String address = galaxies.getAddress();

		if (!lan.isEmpty() && (address == "127.0.0.1" || address == "localhost")) {
			info(true) << "galaxy " << galaxies.getID() << " announced at " << lan << " to the client at " << clientAddress;
			address = lan;
		}

		msg->addGalaxy(
			galaxies.getID(),
			address,
			galaxies.getRandomPort(),
			galaxies.getPingPort()
		);
	}

	return msg;
}
