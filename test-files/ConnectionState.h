// This file contains example enum values to demonstrate
// the functionality of the C++ Enum Stringifier.
//
/// @file ConnectionState.h

#ifndef CONNECTIONSTATE_H
#define CONNECTIONSTATE_H

#include <cstdint>

namespace Comm
{
	/// An enumeration, used to identify the current state of a network connection.
	enum ConnectionState : uint16_t
	{
		// Initialization / Setup
		IDLE,                   										/// Not currently attempting to connect
		RESOLVING_DNS,          										/// DNS lookup in progress
		ESTABLISHING_LINK,      										/// Low-level link negotiation
		AUTHENTICATING,         										/// Authenticating with network or server
		HANDSHAKING,            										/// Protocol handshake in progress

		// Active states
		CONNECTING,             										/// Actively trying to establish connection
		CONNECTED,              										/// Successfully connected
		SECURING_CONNECTION,    										/// TLS/SSL negotiation in progress
		CONNECTION_SECURED,     										/// Secure connection (e.g., HTTPS)

		// Data transfer
		TRANSMITTING,           										/// Sending data
		RECEIVING,              										/// Receiving data
		SYNCHRONIZING,          										/// Syncing state with server

		// Transition states
		RECONNECTING,           										/// Attempting to reconnect after drop
		THROTTLED,              										/// Limited bandwidth by server or client
		ROAMING,                										/// Re-establishing due to network change

		// Degraded / Special states
		LIMITED_CONNECTIVITY,   										/// Connected but no internet
		CAPTIVE_PORTAL_DETECTED,										/// Login/consent page blocking full access

		// Disconnecting / End states
		DISCONNECTING,          										/// Graceful disconnect in progress
		DISCONNECTED,           										/// Fully disconnected
		SHUTDOWN,               										/// Connection object intentionally terminated

		// Failure & Error conditions
		TIMEOUT,                										/// Operation timed out
		DNS_FAILED,             										/// DNS lookup failed
		AUTHENTICATION_FAILED,  										/// Credentials rejected
		HANDSHAKE_FAILED,       										/// SSL/TLS or protocol handshake failure
		CONNECTION_LOST,        										/// Unexpected drop
		NETWORK_UNAVAILABLE,    										/// No interface available (Wi-Fi/cell down)
		PROTOCOL_ERROR,         										/// Unexpected protocol behavior
		FIREWALL_BLOCKED,       										/// Blocked by firewall/security policy
		INTERNAL_ERROR,          										/// Internal client-side failure

		CONNECTION_STATE_COUNT,                                         /// The number of States supported
		CONNECTION_STATE_NONE = 0xFFFF,                                 /// No valid connection state on Apps.
		CONNECTION_STATE_LAST = CONNECTION_STATE_COUNT-1                /// The highest valid ConnectionState ID
	};
}

#endif // CONNECTIONSTATE_H
