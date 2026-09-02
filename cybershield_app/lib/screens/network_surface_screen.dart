// lib/screens/network_surface_screen.dart
import 'package:flutter/material.dart';
import '../services/network_sniffer_service.dart';

class NetworkSurfaceScreen extends StatefulWidget {
  final Map<String, dynamic> telemetry;

  const NetworkSurfaceScreen({super.key, required this.telemetry});

  @override
  State<NetworkSurfaceScreen> createState() => _NetworkSurfaceScreenState();
}

class _NetworkSurfaceScreenState extends State<NetworkSurfaceScreen> {
  final List<DiscoveredHost> _hosts = [];
  bool _isScanning = false;
  int _gatewayPing = -1;
  String _publicIp = "Resolving...";

  @override
  void initState() {
    super.initState();
    _fetchDiagnostics();
    _startSniffer();
  }

  Future<void> _fetchDiagnostics() async {
    final gw = widget.telemetry["gateway_ip"] ?? "Unknown";
    final ping = await NetworkSnifferService.measureGatewayPing(gw);
    final pubIp = await NetworkSnifferService.getPublicIp();

    if (mounted) {
      setState(() {
        _gatewayPing = ping;
        _publicIp = pubIp;
      });
    }
  }

  void _startSniffer() {
    setState(() {
      _hosts.clear();
      _isScanning = true;
    });

    final localIp = widget.telemetry["local_ip"] ?? "127.0.0.1";
    final gatewayIp = widget.telemetry["gateway_ip"] ?? "Unknown";

    NetworkSnifferService.scanSubnet(
      localIp: localIp,
      gatewayIp: gatewayIp,
    ).listen(
      (host) {
        if (mounted) {
          setState(() {
            _hosts.add(host);
          });
        }
      },
      onDone: () {
        if (mounted) setState(() => _isScanning = false);
      },
      onError: (_) {
        if (mounted) setState(() => _isScanning = false);
      },
    );
  }

  String _formatFrequency(int freq) {
    if (freq <= 0) return "N/A";
    if (freq >= 5925) return "${(freq / 1000).toStringAsFixed(1)} GHz (Wi-Fi 6E/7)";
    if (freq >= 4900) return "5.0 GHz (High Throughput)";
    return "2.4 GHz (Legacy / Long Range)";
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final String securityType = widget.telemetry["wifi_security_type"] ?? "UNKNOWN";
    final String localIp = widget.telemetry["local_ip"] ?? "Unknown";
    final String gatewayIp = widget.telemetry["gateway_ip"] ?? "Unknown";
    final String subnetMask = widget.telemetry["subnet_mask"] ?? "/24";
    final List<dynamic> dnsServers = widget.telemetry["dns_servers"] ?? [];
    final bool isCaptive = widget.telemetry["is_captive_portal"] ?? false;
    final int rssi = widget.telemetry["rssi"] ?? 0;
    final int frequency = widget.telemetry["frequency"] ?? 0;
    final int linkSpeed = widget.telemetry["link_speed"] ?? 0;

    final bool isPlaintextDns = dnsServers.any((dns) => dns.toString().startsWith("192.168.") || dns.toString().startsWith("10."));

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Wi-Fi Safety', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        backgroundColor: theme.cardColor,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Interface & Radio Telemetry
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: theme.cardColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: theme.dividerColor),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Connection Details', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primary.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(securityType, style: TextStyle(color: theme.colorScheme.primary, fontSize: 11, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                  Divider(height: 20, color: theme.dividerColor),
                  _buildDetailRow(context, 'Local IP / Subnet', '$localIp $subnetMask'),
                  const SizedBox(height: 8),
                  _buildDetailRow(context, 'Router IP', gatewayIp),
                  const SizedBox(height: 8),
                  _buildDetailRow(context, 'Public IP', _publicIp),
                  const SizedBox(height: 8),
                  _buildDetailRow(context, 'Router Ping', _gatewayPing > 0 ? '$_gatewayPing ms' : 'Testing...'),
                  if (frequency > 0) ...[
                    const SizedBox(height: 8),
                    _buildDetailRow(context, 'Wi-Fi Frequency', _formatFrequency(frequency)),
                    const SizedBox(height: 8),
                    _buildDetailRow(context, 'Signal Strength', '$rssi dBm • $linkSpeed Mbps'),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),

            // DNS & MITM Exposure Card (Plain-English)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: theme.cardColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: (isPlaintextDns || isCaptive) ? theme.colorScheme.error.withOpacity(0.3) : Colors.green.withOpacity(0.3),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    isPlaintextDns ? Icons.warning_amber_rounded : Icons.lock_outline,
                    color: isPlaintextDns ? theme.colorScheme.error : Colors.green,
                    size: 24,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isPlaintextDns ? 'Privacy Warning: Unencrypted Browsing' : 'Secure Private Browsing',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          isPlaintextDns
                              ? 'Your web requests might be visible to others on this network. Consider using a VPN.'
                              : 'Your web requests are encrypted and safe from local snooping.',
                          style: TextStyle(fontSize: 11, color: theme.textTheme.bodyMedium?.color?.withOpacity(0.7)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Subnet Scan Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Text('Devices on this Wi-Fi', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                    const SizedBox(width: 8),
                    if (_isScanning)
                      SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2, color: theme.colorScheme.primary),
                      ),
                  ],
                ),
                TextButton.icon(
                  onPressed: _isScanning
                      ? null
                      : () {
                          _fetchDiagnostics();
                          _startSniffer();
                        },
                  icon: Icon(Icons.refresh, size: 16, color: theme.colorScheme.primary),
                  label: Text('Rescan', style: TextStyle(color: theme.colorScheme.primary, fontSize: 12)),
                ),
              ],
            ),
            const SizedBox(height: 8),

            if (_hosts.isEmpty && !_isScanning)
              Container(
                padding: const EdgeInsets.all(24),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: theme.cardColor,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text('No other devices found on this network.', style: TextStyle(fontSize: 12, color: theme.textTheme.bodyMedium?.color?.withOpacity(0.5))),
              ),

            ..._hosts.map((host) => _buildHostCard(context, host, localIp, gatewayIp)),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(BuildContext context, String label, String value) {
    final theme = Theme.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(fontSize: 12, color: theme.textTheme.bodyMedium?.color?.withOpacity(0.7))),
        Text(value, style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: theme.textTheme.bodyMedium?.color)),
      ],
    );
  }

  Widget _buildHostCard(BuildContext context, DiscoveredHost host, String localIp, String gatewayIp) {
    final theme = Theme.of(context);
    final bool isSelf = host.ip == localIp;
    final bool isGw = host.ip == gatewayIp;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isGw
              ? theme.colorScheme.primary.withOpacity(0.3)
              : (host.openPorts.isNotEmpty ? theme.colorScheme.error.withOpacity(0.2) : theme.dividerColor),
        ),
      ),
      child: Row(
        children: [
          Icon(
            isGw ? Icons.router : (isSelf ? Icons.phone_android : Icons.devices_other),
            size: 22,
            color: isGw ? theme.colorScheme.primary : (isSelf ? Colors.green : theme.iconTheme.color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(host.ip, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                    const SizedBox(width: 6),
                    if (isGw)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(color: theme.colorScheme.primary.withOpacity(0.2), borderRadius: BorderRadius.circular(4)),
                        child: Text('ROUTER', style: TextStyle(fontSize: 9, color: theme.colorScheme.primary, fontWeight: FontWeight.bold)),
                      ),
                    if (isSelf)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(color: Colors.green.withOpacity(0.2), borderRadius: BorderRadius.circular(4)),
                        child: const Text('THIS DEVICE', style: TextStyle(fontSize: 9, color: Colors.green, fontWeight: FontWeight.bold)),
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  _getFriendlyDeviceName(host, isGw, isSelf),
                  style: TextStyle(fontSize: 11, color: isGw ? theme.colorScheme.primary : theme.textTheme.bodyMedium?.color?.withOpacity(0.7), fontWeight: FontWeight.w500),
                ),
                if (host.openPorts.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    children: host.openPorts.map((port) {
                      final name = NetworkSnifferService.commonPortSignatures[port] ?? "Port $port";
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.error.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: theme.colorScheme.error.withOpacity(0.3)),
                        ),
                        child: Text(
                          '$port: $name',
                          style: TextStyle(fontSize: 10, color: theme.colorScheme.error, fontWeight: FontWeight.bold),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _getFriendlyDeviceName(DiscoveredHost host, bool isGw, bool isSelf) {
    if (isGw) return "Wi-Fi Router / Gateway";
    if (isSelf) return "Your Phone / Tablet";
    if (host.deviceType.isNotEmpty && host.deviceType != "Unknown") return host.deviceType;
    return "Connected Device";
  }
}