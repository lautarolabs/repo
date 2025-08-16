import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:barberia_app/models/barber.dart';
import 'package:barberia_app/screens/payment_options.dart'; // ¡Nueva importación!

class AppointmentScreen extends StatefulWidget {
  final Barber barber;

  const AppointmentScreen({super.key, required this.barber});

  @override
  State<AppointmentScreen> createState() => _AppointmentScreenState();
}

class _AppointmentScreenState extends State<AppointmentScreen> {
  DateTime _selectedDay = DateTime.now();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  String? _selectedTime;
  String? _selectedService;

  // Servicios disponibles en Level Studio
  final List<Map<String, dynamic>> services = [
    {'name': 'Corte Clásico', 'duration': 30, 'price': 2500, 'icon': Icons.content_cut},
    {'name': 'Corte + Barba', 'duration': 45, 'price': 3500, 'icon': Icons.face_2},
    {'name': 'Fade + Diseño', 'duration': 40, 'price': 3000, 'icon': Icons.auto_awesome},
    {'name': 'Solo Barba', 'duration': 20, 'price': 1500, 'icon': Icons.face},
    {'name': 'Corte Completo', 'duration': 60, 'price': 4000, 'icon': Icons.star},
  ];

  final List<String> availableTimes = [
    '09:00', '09:30', '10:00', '10:30', '11:00', '11:30',
    '12:00', '12:30', '14:00', '14:30', '15:00', '15:30',
    '16:00', '16:30', '17:00', '17:30', '18:00', '18:30',
  ];

  Set<String> bookedTimes = {};
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadBookedTimes();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _loadBookedTimes() async {
    try {
      final startOfDay = DateTime(_selectedDay.year, _selectedDay.month, _selectedDay.day);
      final endOfDay = startOfDay.add(const Duration(days: 1));

      final snapshot = await FirebaseFirestore.instance
          .collection('appointments')
          .where('barberId', isEqualTo: widget.barber.id)
          .where('date', isGreaterThanOrEqualTo: startOfDay)
          .where('date', isLessThan: endOfDay)
          .get();

      setState(() {
        bookedTimes = snapshot.docs
            .map((doc) => doc.data()['time'] as String)
            .toSet();
      });
    } catch (e) {
      print('Error cargando turnos ocupados: $e');
    }
  }

  List<DateTime> _getAvailableDates() {
    List<DateTime> dates = [];
    for (int i = 0; i < 14; i++) {
      DateTime date = DateTime.now().add(Duration(days: i));
      if (date.weekday != 7) { // No incluir domingos
        dates.add(date);
      }
    }
    return dates;
  }

  String _formatDate(DateTime date) {
    List<String> days = ['', 'Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];
    
    if (date.day == DateTime.now().day && 
        date.month == DateTime.now().month) {
      return 'Hoy\n${date.day}';
    } else if (date.day == DateTime.now().add(const Duration(days: 1)).day &&
               date.month == DateTime.now().month) {
      return 'Mañana\n${date.day}';
    }
    
    return '${days[date.weekday]}\n${date.day}';
  }

  @override
  Widget build(BuildContext context) {
    final availableDates = _getAvailableDates();
    final selectedServiceData = _selectedService != null 
        ? services.firstWhere((s) => s['name'] == _selectedService) 
        : null;
    
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'RESERVAR TURNO',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            letterSpacing: 1,
          ),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Column(
        children: [
          // Header del barbero
          Container(
            width: double.infinity,
            color: Colors.black,
            padding: const EdgeInsets.only(bottom: 20, left: 20, right: 20),
            child: Row(
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                  child: ClipOval(
                    child: Image.network(
                      widget.barber.imageUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          color: Colors.grey[200],
                          child: const Icon(Icons.person, color: Colors.grey),
                        );
                      },
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.barber.name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        widget.barber.specialty,
                        style: TextStyle(
                          color: Colors.grey[300],
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Selección de servicio
                  _buildSectionTitle('ELIGE TU SERVICIO'),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 110,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: services.length,
                      itemBuilder: (context, index) {
                        final service = services[index];
                        final isSelected = _selectedService == service['name'];
                        
                        return Container(
                          width: 120,
                          margin: const EdgeInsets.only(right: 12),
                          child: GestureDetector(
                            onTap: () => setState(() => _selectedService = service['name']),
                            child: Container(
                              decoration: BoxDecoration(
                                color: isSelected ? Colors.black : Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: isSelected ? Colors.black : Colors.grey[300]!,
                                  width: 1,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.05),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    service['icon'],
                                    size: 24,
                                    color: isSelected ? Colors.white : Colors.black,
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    service['name'],
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 11,
                                      color: isSelected ? Colors.white : Colors.black,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '\$${service['price']}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: isSelected ? Colors.white : Colors.grey[600],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                  const SizedBox(height: 30),

                  // Selección de fecha
                  _buildSectionTitle('SELECCIONA LA FECHA'),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 70,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: availableDates.length,
                      itemBuilder: (context, index) {
                        final date = availableDates[index];
                        final isSelected = _selectedDay.day == date.day && 
                                           _selectedDay.month == date.month;
                        
                        return Container(
                          width: 55,
                          margin: const EdgeInsets.only(right: 8),
                          child: GestureDetector(
                            onTap: () {
                              setState(() {
                                _selectedDay = date;
                                _selectedTime = null;
                              });
                              _loadBookedTimes();
                            },
                            child: Container(
                              decoration: BoxDecoration(
                                color: isSelected ? Colors.black : Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: isSelected ? Colors.black : Colors.grey[300]!,
                                ),
                              ),
                              child: Center(
                                child: Text(
                                  _formatDate(date),
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 11,
                                    color: isSelected ? Colors.white : Colors.black,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                  const SizedBox(height: 30),

                  // Selección de horario
                  _buildSectionTitle('ELIGE EL HORARIO'),
                  const SizedBox(height: 12),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 4,
                      crossAxisSpacing: 10.0,
                      mainAxisSpacing: 10.0,
                      childAspectRatio: 2.2,
                    ),
                    itemCount: availableTimes.length,
                    itemBuilder: (context, index) {
                      final time = availableTimes[index];
                      final isBooked = bookedTimes.contains(time);
                      final isSelected = _selectedTime == time;

                      return GestureDetector(
                        onTap: isBooked ? null : () => setState(() => _selectedTime = time),
                        child: Container(
                          decoration: BoxDecoration(
                            color: isBooked
                                ? Colors.grey[200]
                                : isSelected
                                    ? Colors.black
                                    : Colors.white,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: isBooked
                                  ? Colors.grey[300]!
                                  : isSelected
                                      ? Colors.black
                                      : Colors.grey[300]!,
                            ),
                          ),
                          child: Center(
                            child: Text(
                              time,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: isBooked
                                    ? Colors.grey[500]
                                    : isSelected
                                        ? Colors.white
                                        : Colors.black,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),

                  const SizedBox(height: 30),

                  // Información del cliente
                  _buildSectionTitle('TUS DATOS'),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _nameController,
                          decoration: InputDecoration(
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: BorderSide(color: Colors.grey[300]!),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: const BorderSide(color: Colors.black),
                            ),
                            labelText: 'Nombre',
                            labelStyle: TextStyle(color: Colors.grey[600]),
                            contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                          ),
                          textCapitalization: TextCapitalization.words,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: _phoneController,
                          decoration: InputDecoration(
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: BorderSide(color: Colors.grey[300]!),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: const BorderSide(color: Colors.black),
                            ),
                            labelText: 'Teléfono',
                            labelStyle: TextStyle(color: Colors.grey[600]),
                            contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                          ),
                          keyboardType: TextInputType.phone,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 30),

                  // Resumen de la reserva
                  if (selectedServiceData != null && _selectedTime != null) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.grey[50],
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey[200]!),
                      ),
                      child: Column(
                        children: [
                          const Text(
                            'RESUMEN DE TU RESERVA',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                _selectedService!,
                                style: const TextStyle(fontWeight: FontWeight.w500),
                              ),
                              Text(
                                '\$${selectedServiceData['price']}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '$_selectedTime',
                                style: TextStyle(color: Colors.grey[600]),
                              ),
                              Text(
                                '${selectedServiceData['duration']} min',
                                style: TextStyle(color: Colors.grey[600], fontSize: 12),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 100), // Espacio para el botón fijo
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 10,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: SizedBox(
          width: double.infinity,
          height: 50,
          child: ElevatedButton(
            onPressed: (_selectedTime != null && 
                         _nameController.text.isNotEmpty && 
                         _phoneController.text.isNotEmpty &&
                         _selectedService != null) && !_isLoading
                ? () {
                    final selectedServiceData = services.firstWhere(
                      (service) => service['name'] == _selectedService,
                    );
                    
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => PaymentOptionsScreen(
                          barber: widget.barber,
                          selectedDay: _selectedDay,
                          selectedTime: _selectedTime!,
                          selectedService: _selectedService!,
                          customerName: _nameController.text,
                          customerPhone: _phoneController.text,
                          serviceData: selectedServiceData,
                        ),
                      ),
                    );
                  }
                : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.black,
              foregroundColor: Colors.white,
              disabledBackgroundColor: Colors.grey[300],
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              elevation: 0,
            ),
            child: _isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                : const Text(
                    'CONTINUAR',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1,
                    ),
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.bold,
        letterSpacing: 1,
        color: Colors.black,
      ),
    );
  }
}