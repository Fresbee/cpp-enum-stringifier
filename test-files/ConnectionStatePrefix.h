// This file contains example enum values to demonstrate
// the functionality of the C++ Enum Stringifier.
// This file has a prefix on each enum entry to show that the stringifier
// can be configured to handle a common prefix in the enum values,
// which is a common convention in C++ codebases.
//
/// @file ConnectionStatePrefix.h

#ifndef CONNECTIONSTATEPREFIX_H
#define CONNECTIONSTATEPREFIX_H

#include <cstdint>

namespace Network
{
	/// An enumeration, used to identify the current state of a network connection.
	enum ConnectionStatePrefix : uint16_t
	{
		// Initialization / Setup
        CONNECTION_STATE_IDLE,                    /// Not currently attempting to connect
        CONNECTION_STATE_RESOLVING_DNS,           /// DNS lookup in progress
        CONNECTION_STATE_ESTABLISHING_LINK,       /// Low-level link negotiation
        CONNECTION_STATE_AUTHENTICATING,          /// Authenticating with network or server
        CONNECTION_STATE_HANDSHAKING,             /// Protocol handshake in progress

        // Active states
        CONNECTION_STATE_CONNECTING,              /// Actively trying to establish connection
        CONNECTION_STATE_CONNECTED,               /// Successfully connected
        CONNECTION_STATE_SECURING_CONNECTION,     /// TLS/SSL negotiation in progress
        CONNECTION_STATE_CONNECTION_SECURED,      /// Secure connection (e.g., HTTPS)

        // Data transfer
        CONNECTION_STATE_TRANSMITTING,            /// Sending data
        CONNECTION_STATE_RECEIVING,               /// Receiving data
        CONNECTION_STATE_SYNCHRONIZING,           /// Syncing state with server

        // Transition states
        CONNECTION_STATE_RECONNECTING,            /// Attempting to reconnect after drop
        CONNECTION_STATE_THROTTLED,               /// Limited bandwidth by server or client
        CONNECTION_STATE_ROAMING,                 /// Re-establishing due to network change

        // Degraded / Special states
        CONNECTION_STATE_LIMITED_CONNECTIVITY,    /// Connected but no internet
        CONNECTION_STATE_CAPTIVE_PORTAL_DETECTED, /// Login/consent page blocking full access

        // Disconnecting / End states
        CONNECTION_STATE_DISCONNECTING,           /// Graceful disconnect in progress
        CONNECTION_STATE_DISCONNECTED,            /// Fully disconnected
        CONNECTION_STATE_SHUTDOWN,                /// Connection object intentionally terminated

        // Failure & Error conditions
        CONNECTION_STATE_TIMEOUT,                 /// Operation timed out
        CONNECTION_STATE_DNS_FAILED,              /// DNS lookup failed
        CONNECTION_STATE_AUTHENTICATION_FAILED,   /// Credentials rejected
        CONNECTION_STATE_HANDSHAKE_FAILED,        /// SSL/TLS or protocol handshake failure
        CONNECTION_STATE_CONNECTION_LOST,         /// Unexpected drop
        CONNECTION_STATE_NETWORK_UNAVAILABLE,     /// No interface available (Wi-Fi/cell down)
        CONNECTION_STATE_PROTOCOL_ERROR,          /// Unexpected protocol behavior
        CONNECTION_STATE_FIREWALL_BLOCKED,        /// Blocked by firewall/security policy
        CONNECTION_STATE_INTERNAL_ERROR,          /// Internal client-side failure

        CONNECTION_STATE_COUNT,                   /// The number of States supported
        CONNECTION_STATE_NONE = 0xFFFF,           /// No valid connection state on Apps.
        CONNECTION_STATE_LAST = CONNECTION_STATE_COUNT - 1 /// The highest valid
	};
}

#endif // CONNECTIONSTATEPREFIX_H
