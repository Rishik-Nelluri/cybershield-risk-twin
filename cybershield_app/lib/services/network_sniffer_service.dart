// lib/services/network_sniffer_service.dart
import 'dart:async';
import 'dart:convert';
import 'dart:io';

class DiscoveredHost {
  final String ip;
  final List<int> openPorts;
  final bool isGateway;
  final String deviceType;

  DiscoveredHost({
    required this.ip,
    required this.openPorts,
    this.isGateway = false,
    required this.deviceType,
  });
}

class NetworkSnifferService {
  // Common service ports for endpoint identification
  static const Map<int, String> commonPortSignatures = {
    22: "SSH",
    23: "Telnet (Insecure)",
    53: "DNS Resolver",
    80: "HTTP Web",
    443: "HTTPS Web",
    445: "SMB Share",
    554: "RTSP Camera",
    8080: "Alt HTTP",
    5555: "ADB Debugging",
  };

  /// Calculates Gateway Round-Trip Latency in milliseconds
  static Future<int> measureGatewayPing(String gatewayIp) async {
    if (gatewayIp == "Unknown" || gatewayIp == "0.0.0.0") return -1;
    final stopwatch = Stopwatch()..start();
    try {
      final socket = await Socket.connect(
        gatewayIp,
        80,
        timeout: const Duration(milliseconds: 350),
      );
      stopwatch.stop();
      socket.destroy();
      return stopwatch.elapsedMilliseconds;
    } catch (_) {
      try {
        final socket = await Socket.connect(
          gatewayIp,
          53,
          timeout: const Duration(milliseconds: 350),
        );
        stopwatch.stop();
        socket.destroy();
        return stopwatch.elapsedMilliseconds;
      } catch (_) {
        return stopwatch.elapsedMilliseconds > 0 ? stopwatch.elapsedMilliseconds : -1;
      }
    }
  }

  /// Fetches Public IP egress address asynchronously
  static Future<String> getPublicIp() async {
    try {
      final client = HttpClient()..connectionTimeout = const Duration(seconds: 3);
      final request = await client.getUrl(Uri.parse('https://api.ipify.org?format=json'));
      final response = await request.close();
      if (response.statusCode == 200) {
        final body = await response.transform(utf8.decoder).join();
        final data = jsonDecode(body);
        return data['ip'] ?? 'Unavailable';
      }
    } catch (_) {}
    return 'Offline / Hidden';
  }

  /// Asynchronously probes the local subnet window for active devices & open ports
  static Stream<DiscoveredHost> scanSubnet({
    required String localIp,
    required String gatewayIp,
  }) async* {
    if (localIp == "127.0.0.1" || localIp == "0.0.0.0") return;

    final parts = localIp.split('.');
    if (parts.length != 4) return;
    final subnetPrefix = "${parts[0]}.${parts[1]}.${parts[2]}";

    final probePorts = commonPortSignatures.keys.toList();

    for (int i = 1; i <= 35; i++) {
      final targetIp = "$subnetPrefix.$i";
      final openPorts = <int>[];

      for (final port in probePorts) {
        try {
          final socket = await Socket.connect(
            targetIp,
            port,
            timeout: const Duration(milliseconds: 90),
          );
          openPorts.add(port);
          socket.destroy();
        } catch (_) {}
      }

      if (openPorts.isNotEmpty || targetIp == gatewayIp || targetIp == localIp) {
        String type = "Unknown Node";
        if (targetIp == gatewayIp) {
          type = "Router / Gateway";
        } else if (openPorts.contains(554)) {
          type = "IP Camera / Media Streamer";
        } else if (openPorts.contains(445)) {
          type = "Windows / SMB Server";
        } else if (openPorts.contains(22)) {
          type = "Linux / SSH Server";
        } else if (openPorts.contains(5555)) {
          type = "Android Debug Host";
        } else if (openPorts.contains(80) || openPorts.contains(8080) || openPorts.contains(443)) {
          type = "Web Service / IoT";
        }

        yield DiscoveredHost(
          ip: targetIp,
          openPorts: openPorts,
          isGateway: targetIp == gatewayIp,
          deviceType: type,
        );
      }
    }
  }
}