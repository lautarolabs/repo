import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:barberia_app/models/barber.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

class PaymentOptionsScreen extends StatefulWidget {
  final Barber barber;
  final DateTime selectedDay;
  final String selectedTime;
  final String selectedService;
  final String customerName;
  final String customerPhone;
  final Map<String, dynamic> serviceData;

  const PaymentOptionsScreen({
    super.key,
    required this.barber,
    required this.selectedDay,
    required this.selectedTime,
    required this.selectedService,
    required this.customerName,
    required this.customerPhone,
    required this.serviceData,
  });

  @override
  State<PaymentOptionsScreen> createState() => _PaymentOptionsScreenState();
}

class _PaymentOptionsScreenState extends State<PaymentOptionsScreen> {
  bool _isLoading = false;
  
  // Configuración de Mercado Pago
  final String _accessToken = 'APP_USR-6075969054253999-081320-fa2c952ebe04f3bbf58047670bb52f57-806819704'; // Reemplaza con tu access token

  Future<void> _processPayment(String method) async {
    setState(() => _isLoading = true);

    try {
      final appointmentData = {
        'barberId': widget.barber.id,
        'barberName': widget.barber.name,
        'customerName': widget.customerName.trim(),
        'customerPhone': widget.customerPhone.trim(),
        'date': DateTime(widget.selectedDay.year, widget.selectedDay.month, widget.selectedDay.day),
        'time': widget.selectedTime,
        'service': widget.selectedService,
        'price': widget.serviceData['price'],
        'duration': widget.serviceData['duration'],
        'paymentMethod': method,
        'status': method == 'in_person' ? 'pending' : 'paid',
        'createdAt': FieldValue.serverTimestamp(),
      };

      await FirebaseFirestore.instance.collection('appointments').add(appointmentData);

      if (mounted) {
        _showSuccessDialog();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al procesar la reserva: $e'),
            backgroundColor: Colors.red[600],
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _processMercadoPagoPayment() async {
    setState(() => _isLoading = true);
    
    try {
      // Crear preferencia de pago usando la API REST de Mercado Pago
      final preferenceUrl = await _createPaymentPreference();
      
      if (preferenceUrl != null) {
        // Abrir URL de pago en el navegador
        await _launchPaymentUrl(preferenceUrl);
        
        // Simular confirmación de pago (en una implementación real, 
        // necesitarías webhooks para confirmar el pago)
        await _showPaymentConfirmationDialog();
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Error al crear la preferencia de pago'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al iniciar el pago: $e'),
            backgroundColor: Colors.red[600],
          ),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<String?> _createPaymentPreference() async {
    try {
      final headers = {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $_accessToken',
      };

      final body = {
        'items': [
          {
            'title': widget.selectedService,
            'description': 'Reserva con ${widget.barber.name}',
            'quantity': 1,
            'currency_id': 'ARS',
            'unit_price': (widget.serviceData['price'] as int).toDouble(),
          }
        ],
        'payer': {
          'name': widget.customerName,
          'email': 'cliente@ejemplo.com',
          'phone': {
            'number': widget.customerPhone,
          }
        },
        'back_urls': {
          'success': 'https://www.tu-app.com/success',
          'failure': 'https://www.tu-app.com/failure',
          'pending': 'https://www.tu-app.com/pending'
        },
        'auto_return': 'approved',
        'external_reference': 'barberia_${DateTime.now().millisecondsSinceEpoch}',
      };

      final response = await http.post(
        Uri.parse('https://api.mercadopago.com/checkout/preferences'),
        headers: headers,
        body: json.encode(body),
      );

      if (response.statusCode == 201) {
        final responseData = json.decode(response.body);
        return responseData['init_point']; // URL para redireccionar al pago
      } else {
        print('Error en la respuesta: ${response.statusCode} - ${response.body}');
        return null;
      }
    } catch (e) {
      print('Error al crear preferencia: $e');
      return null;
    }
  }

  Future<void> _launchPaymentUrl(String url) async {
    final Uri uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
    } else {
      throw 'No se pudo abrir la URL de pago';
    }
  }

  Future<void> _showPaymentConfirmationDialog() async {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Icon(
            Icons.payment,
            color: Colors.blue,
            size: 60,
          ),
          content: const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Confirmar Pago',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 10),
              Text(
                '¿Has completado el pago exitosamente?',
                textAlign: TextAlign.center,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                // No procesar la reserva si se cancela
              },
              child: const Text(
                'NO',
                style: TextStyle(color: Colors.red),
              ),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                _processPayment('mercadopago');
              },
              child: const Text(
                'SÍ, PAGUÉ',
                style: TextStyle(color: Colors.green),
              ),
            ),
          ],
        );
      },
    );
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Icon(
            Icons.check_circle_outline,
            color: Colors.green,
            size: 60,
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                '¡RESERVA CONFIRMADA!',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              Text(
                'Tu reserva con ${widget.barber.name} para ${widget.selectedService} el ${_formatDate(widget.selectedDay)} a las ${widget.selectedTime} ha sido exitosa.',
                textAlign: TextAlign.center,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                Navigator.of(context).popUntil((route) => route.isFirst);
              },
              child: const Text(
                'ACEPTAR',
                style: TextStyle(color: Colors.black),
              ),
            ),
          ],
        );
      },
    );
  }

  String _formatDate(DateTime date) {
    return "${date.day}/${date.month}/${date.year}";
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text('Método de Pago'),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              '¿Cómo prefieres pagar?',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 30),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.black,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: _isLoading ? null : () => _processPayment('in_person'),
              child: const Text(
                'PAGAR EN EL ESTABLECIMIENTO',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: _isLoading ? null : _processMercadoPagoPayment,
              child: _isLoading
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text(
                      'PAGAR AHORA CON MERCADO PAGO',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}