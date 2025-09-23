import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'dart:developer' as developer;
import 'package:http/http.dart' as http; // 👈 Importado para AppConfig

void main() {
  runApp(const RoyaleNaturalsApp());
}

// 📡 CLASE DE CONFIGURACIÓN REMOTA
class AppConfig {
  // Valores por defecto (en caso de que falle la carga remota)
  static String whatsappNumber = '528132466252';
  static double nationalShippingCostPerPackage = 360.0;
  static double minimumOrderAmount = 1000.0;

  static Future<void> loadConfig() async {
    // 👇 URL de tu archivo config.json en Firebase Hosting
    const configUrl = 'https://royale-naturals-config.web.app/config.json';

    try {
      final response = await http.get(Uri.parse(configUrl));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        // Actualizamos los valores con lo que viene del archivo remoto
        whatsappNumber = data['whatsapp_number'] ?? whatsappNumber;
        nationalShippingCostPerPackage = (data['national_shipping_cost_per_package'] as num?)?.toDouble() ?? nationalShippingCostPerPackage;
        minimumOrderAmount = (data['minimum_order_amount'] as num?)?.toDouble() ?? minimumOrderAmount;
        developer.log('✅ Configuración remota cargada exitosamente.');
      } else {
        developer.log('⚠️ Error al cargar config remota. Status: ${response.statusCode}');
      }
    } catch (e) {
      developer.log('❌ Error al cargar config remota: $e');
    }
  }
}

// 🧠 ESTADO GLOBAL DEL CARRITO Y ENVÍO
class AppData {
  static final List<CartItem> cart = [];
  static String? selectedShipping;
}

class RoyaleNaturalsApp extends StatelessWidget {
  const RoyaleNaturalsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Royale Natural’s - Mayoreo',
      theme: ThemeData(
        primarySwatch: Colors.orange,
        scaffoldBackgroundColor: const Color(0xFFF9F5F0),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.orange,
          centerTitle: true,
          titleTextStyle: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.orange[800],
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            padding: const EdgeInsets.symmetric(vertical: 16),
            textStyle: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
        ),
      ),
      home: const MainPage(),
      debugShowCheckedModeBanner: false,
    );
  }
}

// 🎯 PÁGINA PRINCIPAL CON TABS
class MainPage extends StatefulWidget {
  const MainPage({super.key});

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Royale Natural’s'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Inicio', icon: Icon(Icons.home)),
            Tab(text: 'Ofertas', icon: Icon(Icons.local_offer)),
            Tab(text: 'Perfil', icon: Icon(Icons.person)),
          ],
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.orange[100],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: const [
          HomePage(),
          OffersPage(),
          ProfilePage(),
        ],
      ),
    );
  }
}

// 🏠 PÁGINA DE INICIO
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  bool _configLoaded = false; // 👈 Variable para cargar config solo una vez

  @override
  Widget build(BuildContext context) {
    // 👇 Carga la configuración remota (solo una vez por sesión)
    if (!_configLoaded) {
      _configLoaded = true;
      AppConfig.loadConfig();
    }

    final subtotal = AppData.cart.fold(0.0, (sum, item) => sum + (item.product.price * item.quantity));
    final totalWeight = AppData.cart.fold(0.0, (sum, item) => sum + (item.product.weight * item.quantity));
    double shippingCost = 0;
    if (AppData.selectedShipping == 'national') {
      final packages = (totalWeight / 34).ceil();
      // 👇 Usa el valor de la configuración remota
      shippingCost = packages * AppConfig.nationalShippingCostPerPackage;
    }
    final total = subtotal + shippingCost;

    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 30, bottom: 20),
              child: Align(
                alignment: Alignment.center,
                child: Image.asset(
                  'assets/images/logo.png',
                  height: 120,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) => const Icon(Icons.error),
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.orange.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'Mayoreo exclusivo — Mínimo \$${AppConfig.minimumOrderAmount.toStringAsFixed(2)} MXN por pedido',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.orange,
                ),
              ),
            ),
            const SizedBox(height: 40),
            const Text(
              'Nuestras Categorías',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Colors.orange,
              ),
            ),
            const SizedBox(height: 20),
            Column(
              children: [
                _buildCategoryCard('Capilar y Tratamientos', 'assets/images/categories/capilar.png'),
                const SizedBox(height: 24),
                _buildCategoryCard('Cuidado Facial', 'assets/images/categories/facial.png'),
                const SizedBox(height: 24),
                _buildCategoryCard('Geles y Cremas', 'assets/images/categories/geles.png'),
                const SizedBox(height: 24),
                _buildCategoryCard('Salud y Bienestar', 'assets/images/categories/salud.png'),
                const SizedBox(height: 24),
                _buildCategoryCard('Productos de Limpieza', 'assets/images/categories/limpieza.png'),
              ],
            ),
            const SizedBox(height: 40),
            _buildCart(subtotal, totalWeight, shippingCost, total),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryCard(String title, String imageUrl) {
    return InkWell(
      onTap: () {
        List<Product> products;
        switch (title) {
          case 'Capilar y Tratamientos':
            products = _capilarProducts;
            break;
          case 'Cuidado Facial':
            products = _facialProducts;
            break;
          case 'Geles y Cremas':
            products = _gelesProducts;
            break;
          case 'Salud y Bienestar':
            products = _saludProducts;
            break;
          case 'Productos de Limpieza':
            products = _limpiezaProducts;
            break;
          default:
            Fluttertoast.showToast(msg: 'Sección "$title" (próximamente)');
            return;
        }
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => CatalogPage(
              title: title,
              products: products,
              onAddToCart: _showQuantityDialog,
            ),
          ),
        );
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.asset(
              imageUrl,
              fit: BoxFit.cover,
              height: 200,
              width: double.infinity,
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  color: Colors.grey[300],
                  child: const Center(child: Icon(Icons.broken_image, color: Colors.grey)),
                );
              },
            ),
          ),
          Container(
            margin: const EdgeInsets.only(top: 8),
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
            decoration: BoxDecoration(
              color: Colors.orange[800],
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.orange[600]!, width: 1),
              boxShadow: [
                BoxShadow(
                  color: Colors.orange[600]!.withOpacity(0.3),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCart(double subtotal, double totalWeight, double shippingCost, double total) {
    return Card(
      margin: const EdgeInsets.all(16),
      elevation: 8,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Text(
              'Carrito de Compras',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.orange),
            ),
            const SizedBox(height: 24),
            if (AppData.cart.isEmpty)
              Container(
                padding: const EdgeInsets.all(20),
                child: const Text(
                  'Tu carrito está vacío',
                  style: TextStyle(color: Colors.grey, fontSize: 16),
                ),
              )
            else ...[
              for (var item in AppData.cart)
                _buildCartItem(item),
              const Divider(height: 32, thickness: 1.5),
            ],
            const SizedBox(height: 16),
            _buildCartRow('Subtotal:', '\$${subtotal.toStringAsFixed(2)} MXN'),
            _buildCartRow('Peso total:', '${totalWeight.toStringAsFixed(2)} kg'),
            if (AppData.selectedShipping != null)
              _buildCartRow(
                'Envío:',
                AppData.selectedShipping == 'local'
                    ? 'Local (Monterrey)'
                    : AppData.selectedShipping == 'pickup'
                        ? 'Recoger en Sucursal'
                        : 'Nacional - \$${shippingCost.toStringAsFixed(2)} MXN',
              ),
            const SizedBox(height: 20),
            Text(
              'Total Final: \$${total.toStringAsFixed(2)} MXN',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.orange),
            ),
            const SizedBox(height: 24),
            _buildShippingSelector(),
            const SizedBox(height: 24),
            InkWell(
              onTap: () {
                if (AppData.cart.isEmpty) {
                  Fluttertoast.showToast(msg: 'Tu carrito está vacío');
                  return;
                }
                if (AppData.selectedShipping == null) {
                  Fluttertoast.showToast(msg: 'Selecciona un tipo de envío');
                  return;
                }
                _showCustomerDataDialog();
              },
              child: Container(
                width: double.infinity,
                margin: const EdgeInsets.only(top: 8),
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.orange[800],
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.orange[600]!.withOpacity(0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 20,
                      height: 20,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white,
                      ),
                      child: Image.asset(
                        'assets/icons/whatsapp.png',
                        width: 16,
                        height: 16,
                        color: Colors.green,
                        errorBuilder: (context, error, stackTrace) => const Icon(Icons.error, size: 16, color: Colors.green),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'Finalizar Pedido',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCartRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
          Text(value, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _buildCartItem(CartItem item) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.product.name,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Text('\$${item.product.price} MXN x ${item.quantity}'),
              ],
            ),
          ),
          Row(
            children: [
              IconButton(
                onPressed: () {
                  setState(() {
                    item.quantity--;
                    if (item.quantity <= 0) {
                      AppData.cart.remove(item);
                    }
                  });
                },
                icon: const Icon(Icons.remove, color: Colors.orange),
              ),
              Text('${item.quantity}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              IconButton(
                onPressed: () {
                  setState(() {
                    item.quantity++;
                  });
                },
                icon: const Icon(Icons.add, color: Colors.orange),
              ),
              IconButton(
                onPressed: () {
                  setState(() {
                    AppData.cart.remove(item);
                  });
                },
                icon: const Icon(Icons.delete, color: Colors.red),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildShippingSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Selecciona tipo de envío:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        const SizedBox(height: 12),
        _buildShippingOption('local', 'Envío Local (Monterrey)', Icons.location_on),
        const SizedBox(height: 8),
        _buildShippingOption('national', 'Envío Nacional', Icons.local_shipping),
        const SizedBox(height: 8),
        _buildShippingOption('pickup', 'Recoger en Sucursal', Icons.store),
      ],
    );
  }

  Widget _buildShippingOption(String value, String title, IconData icon) {
    return Card(
      color: AppData.selectedShipping == value ? Colors.orange[50] : Colors.grey[50],
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: Icon(icon, color: Colors.orange[800]),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w600),
          textAlign: TextAlign.center,
        ),
        onTap: () {
          setState(() {
            AppData.selectedShipping = value;
            Fluttertoast.showToast(msg: 'Seleccionado: $title');
          });
        },
      ),
    );
  }

  void _addToCart(Product product, int quantity) {
    setState(() {
      final existingIndex = AppData.cart.indexWhere((item) => item.product.id == product.id);
      if (existingIndex >= 0) {
        AppData.cart[existingIndex].quantity += quantity;
      } else {
        AppData.cart.add(CartItem(product: product, quantity: quantity));
      }
    });
    Fluttertoast.showToast(msg: '✓ Agregado al carrito');
  }

  void _showQuantityDialog(Product product) {
    int quantity = 1;
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('¿Cuántas piezas?', style: TextStyle(fontWeight: FontWeight.bold)),
          content: StatefulBuilder(
            builder: (BuildContext dialogContext, StateSetter setState) {
              return Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                      decoration: BoxDecoration(
                        color: Colors.grey[50],
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.orange.withOpacity(0.1),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          Material(
                            color: Colors.transparent,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(50),
                              onTap: () {
                                if (quantity > 1) {
                                  setState(() => quantity--);
                                }
                              },
                              child: Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: Colors.orange[100],
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.remove, color: Colors.orange, size: 24),
                              ),
                            ),
                          ),
                          Text(
                            '$quantity',
                            style: const TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.bold,
                              color: Colors.black,
                            ),
                          ),
                          Material(
                            color: Colors.transparent,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(50),
                              onTap: () {
                                setState(() => quantity++);
                              },
                              child: Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: Colors.orange[100],
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.add, color: Colors.orange, size: 24),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar', style: TextStyle(color: Colors.grey, fontSize: 14)),
            ),
            SizedBox(
              width: 120,
              child: ElevatedButton(
                onPressed: () {
                  if (quantity < 1) {
                    Fluttertoast.showToast(msg: 'La cantidad debe ser al menos 1');
                    return;
                  }
                  Navigator.pop(context);
                  _addToCart(product, quantity);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange[800],
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                child: const Text('Agregar', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        );
      },
    );
  }

  void _showCustomerDataDialog() async {
    final prefs = await SharedPreferences.getInstance();
    final fullNameController = TextEditingController(text: prefs.getString('fullName') ?? '');
    final phoneController = TextEditingController(text: prefs.getString('phone') ?? '');
    final streetController = TextEditingController(text: prefs.getString('street') ?? '');
    final numberController = TextEditingController(text: prefs.getString('number') ?? '');
    final neighborhoodController = TextEditingController(text: prefs.getString('neighborhood') ?? '');
    final cityController = TextEditingController(text: prefs.getString('city') ?? '');
    final stateController = TextEditingController(text: prefs.getString('state') ?? '');
    final postalCodeController = TextEditingController(text: prefs.getString('postalCode') ?? '');
    final emailController = TextEditingController(text: prefs.getString('email') ?? '');

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Ingresa tus datos', style: TextStyle(fontWeight: FontWeight.bold)),
          content: SingleChildScrollView(
            child: Container(
              padding: const EdgeInsets.all(16),
              width: double.infinity,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildFormRow(Icons.person, 'Nombre completo *', fullNameController),
                  const SizedBox(height: 12),
                  _buildFormRow(Icons.phone, 'Teléfono *', phoneController),
                  const SizedBox(height: 12),
                  _buildFormRow(Icons.home, 'Calle *', streetController),
                  const SizedBox(height: 12),
                  _buildFormRow(Icons.door_back_door, 'Número *', numberController),
                  const SizedBox(height: 12),
                  _buildFormRow(Icons.map, 'Colonia *', neighborhoodController),
                  const SizedBox(height: 12),
                  _buildFormRow(Icons.location_city, 'Municipio *', cityController),
                  const SizedBox(height: 12),
                  _buildFormRow(Icons.flag, 'Estado *', stateController),
                  const SizedBox(height: 12),
                  _buildFormRow(Icons.pin_drop, 'Código Postal *', postalCodeController),
                  const SizedBox(height: 12),
                  _buildFormRow(Icons.email, 'Correo electrónico *', emailController),
                ],
              ),
            ),
          ),
          actions: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancelar', style: TextStyle(color: Colors.grey)),
                ),
                SizedBox(
                  width: 140,
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      if (fullNameController.text.isEmpty ||
                          phoneController.text.isEmpty ||
                          streetController.text.isEmpty ||
                          numberController.text.isEmpty ||
                          neighborhoodController.text.isEmpty ||
                          cityController.text.isEmpty ||
                          stateController.text.isEmpty ||
                          postalCodeController.text.isEmpty ||
                          emailController.text.isEmpty) {
                        Fluttertoast.showToast(msg: 'Completa todos los campos');
                        return;
                      }
                      if (!RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(emailController.text.trim())) {
                        Fluttertoast.showToast(msg: 'Correo inválido');
                        return;
                      }
                      final phone = phoneController.text.trim();
                      if (!RegExp(r'^[0-9]{10,15}$').hasMatch(phone)) {
                        Fluttertoast.showToast(msg: 'Teléfono inválido (solo números, 10-15 dígitos)');
                        return;
                      }

                      Navigator.pop(context);

                      final customer = CustomerData(
                        fullName: fullNameController.text.trim(),
                        phone: phone,
                        street: streetController.text.trim(),
                        number: numberController.text.trim(),
                        neighborhood: neighborhoodController.text.trim(),
                        city: cityController.text.trim(),
                        state: stateController.text.trim(),
                        postalCode: postalCodeController.text.trim(),
                        email: emailController.text.trim(),
                      );

                      // Guardar datos del cliente
                      await OrderManager.saveCustomer(customer);

                      // Calcular totales
                      final subtotal = AppData.cart.fold(0.0, (sum, item) => sum + (item.product.price * item.quantity));
                      double shippingCost = 0;
                      if (AppData.selectedShipping == 'national') {
                        final totalWeight = AppData.cart.fold(0.0, (sum, item) => sum + (item.product.weight * item.quantity));
                        final packages = (totalWeight / 34).ceil();
                        // 👇 Usa config remota
                        shippingCost = packages * AppConfig.nationalShippingCostPerPackage;
                      }
                      final total = subtotal + shippingCost;

                      // 👇 Validar mínimo de pedido (usando el valor remoto)
                      if (total < AppConfig.minimumOrderAmount) {
                        Fluttertoast.showToast(msg: 'El pedido mínimo es \$${AppConfig.minimumOrderAmount.toStringAsFixed(2)} MXN');
                        return;
                      }

                      // Crear y guardar pedido
                      final orderId = DateTime.now().millisecondsSinceEpoch.toString();
                      final order = Order(
                        id: orderId,
                        customer: customer,
                        items: List.from(AppData.cart),
                        total: total,
                        shippingType: AppData.selectedShipping == 'local' ? 'Local' : AppData.selectedShipping == 'pickup' ? 'Recoger' : 'Nacional',
                        date: DateTime.now(),
                      );

                      await OrderManager.saveOrder(order);

                      _generateAndLaunchWhatsAppMessage(customer);
                    },
                    icon: const Icon(Icons.send, size: 18, color: Colors.white),
                    label: const Text('Enviar Pedido', style: TextStyle(fontWeight: FontWeight.bold)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange[800],
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  Widget _buildFormRow(IconData icon, String hintText, TextEditingController controller) {
    return Row(
      children: [
        Icon(icon, size: 18, color: Colors.grey),
        const SizedBox(width: 8),
        Expanded(
          child: TextField(
            controller: controller,
            decoration: InputDecoration(
              hintText: hintText,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: Colors.grey[300]!),
              ),
              isDense: true,
            ),
            maxLines: 1,
          ),
        ),
      ],
    );
  }

  void _generateAndLaunchWhatsAppMessage(CustomerData customer) {
    final List<String> lines = [
      '*¡NUEVO PEDIDO DE MAYOREO - ROYALE NATURAL’S!*',
      '',
      '*DATOS DEL CLIENTE:*',
      '• Nombre: ${customer.fullName}',
      '• Teléfono: ${customer.phone}',
      '• Email: ${customer.email}',
      '• Dirección: ${customer.street} #${customer.number}, ${customer.neighborhood}, ${customer.city}, ${customer.state}, CP ${customer.postalCode}',
      '',
      '*DETALLES DEL PEDIDO:*',
    ];
    for (var item in AppData.cart) {
      lines.add('• ${item.product.name} (${item.product.volume}) x${item.quantity} = \$${(item.product.price * item.quantity).toStringAsFixed(2)} MXN');
    }
    final subtotal = AppData.cart.fold(0.0, (sum, item) => sum + (item.product.price * item.quantity));
    final totalWeight = AppData.cart.fold(0.0, (sum, item) => sum + (item.product.weight * item.quantity));
    double shippingCost = 0;
    if (AppData.selectedShipping == 'national') {
      final packages = (totalWeight / 34).ceil();
      shippingCost = packages * AppConfig.nationalShippingCostPerPackage; // 👇 Usa config remota
    }
    final total = subtotal + shippingCost;
    lines.addAll([
      '',
      '*Subtotal:* \$${subtotal.toStringAsFixed(2)} MXN',
      '*Peso total (con envases):* ${totalWeight.toStringAsFixed(2)} kg',
      '*Tipo de envío:* ${AppData.selectedShipping == 'local' ? 'Local (Monterrey)' : AppData.selectedShipping == 'pickup' ? 'Recoger en Sucursal' : 'Nacional'}',
    ]);
    if (AppData.selectedShipping == 'national') {
      lines.add('*Costo de envío:* \$${shippingCost.toStringAsFixed(2)} MXN (${(totalWeight / 34).ceil()} paquete(s))');
    } else if (AppData.selectedShipping == 'local') {
      lines.add('*Costo de envío:* Se confirmará al contactar');
    } else if (AppData.selectedShipping == 'pickup') {
      lines.add('*Sin costo de envío - Recogerás en sucursal*');
    }
    lines.add('');
    lines.add('*TOTAL FINAL:* \$${total.toStringAsFixed(2)} MXN');
    lines.add('');
    lines.add('*¡Gracias! Por favor confirma este pedido y los datos.');

    final message = Uri.encodeComponent(lines.join('\n'));
    // 👇 Usa el número de la configuración remota
    final phoneNumber = AppConfig.whatsappNumber;
    Uri url = Uri.parse('https://wa.me/$phoneNumber?text=$message');

    canLaunchUrl(url).then((bool canLaunch) {
      if (!canLaunch) {
        url = Uri.parse('https://api.whatsapp.com/send?phone=$phoneNumber&text=$message');
      }
      launchUrl(url).then((_) {
        Fluttertoast.showToast(msg: 'WhatsApp abierto con el mensaje listo');
        setState(() {
          AppData.cart.clear();
          AppData.selectedShipping = null;
        });
      }).catchError((error) {
        Fluttertoast.showToast(msg: 'Error al abrir WhatsApp: $error');
        developer.log('Error launching WhatsApp: $error');
      });
    }).catchError((error) {
      Fluttertoast.showToast(msg: 'No se puede abrir WhatsApp');
      developer.log('Error checking canLaunchUrl: $error');
    });
  }
}

// MODELOS
class Product {
  final int id;
  final String name;
  final String description;
  final double price;
  final double weight;
  final String volume;
  final String imageUrl;

  Product({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.weight,
    required this.volume,
    required this.imageUrl,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'price': price,
        'weight': weight,
        'volume': volume,
        'imageUrl': imageUrl,
      };

  factory Product.fromJson(Map<String, dynamic> json) => Product(
        id: json['id'] ?? 0,
        name: json['name'] ?? 'Producto sin nombre',
        description: json['description'] ?? 'Sin descripción',
        price: (json['price'] as num?)?.toDouble() ?? 0.0,
        weight: (json['weight'] as num?)?.toDouble() ?? 0.0,
        volume: json['volume'] ?? 'N/A',
        imageUrl: json['imageUrl'] ?? 'assets/images/placeholder.png',
      );
}

class CartItem {
  final Product product;
  int quantity;

  CartItem({required this.product, required this.quantity});

  Map<String, dynamic> toJson() => {
        'product': product.toJson(),
        'quantity': quantity,
      };

  factory CartItem.fromJson(Map<String, dynamic> json) => CartItem(
        product: Product.fromJson(json['product'] ?? {}),
        quantity: json['quantity'] ?? 1,
      );
}

class CustomerData {
  final String fullName;
  final String phone;
  final String street;
  final String number;
  final String neighborhood;
  final String city;
  final String state;
  final String postalCode;
  final String email;

  CustomerData({
    required this.fullName,
    required this.phone,
    required this.street,
    required this.number,
    required this.neighborhood,
    required this.city,
    required this.state,
    required this.postalCode,
    required this.email,
  });

  Map<String, dynamic> toJson() => {
        'fullName': fullName,
        'phone': phone,
        'street': street,
        'number': number,
        'neighborhood': neighborhood,
        'city': city,
        'state': state,
        'postalCode': postalCode,
        'email': email,
      };

  factory CustomerData.fromJson(Map<String, dynamic> json) => CustomerData(
        fullName: json['fullName'] ?? '',
        phone: json['phone'] ?? '',
        street: json['street'] ?? '',
        number: json['number'] ?? '',
        neighborhood: json['neighborhood'] ?? '',
        city: json['city'] ?? '',
        state: json['state'] ?? '',
        postalCode: json['postalCode'] ?? '',
        email: json['email'] ?? '',
      );
}

// 📂 MODELO DE PEDIDO
class Order {
  final String id;
  final CustomerData customer;
  final List<CartItem> items;
  final double total;
  final String shippingType;
  final DateTime date;

  Order({
    required this.id,
    required this.customer,
    required this.items,
    required this.total,
    required this.shippingType,
    required this.date,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'customer': customer.toJson(),
        'items': items.map((item) => item.toJson()).toList(),
        'total': total,
        'shippingType': shippingType,
        'date': date.toIso8601String(),
      };

  factory Order.fromJson(Map<String, dynamic> json) => Order(
        id: json['id'] ?? 'unknown',
        customer: CustomerData.fromJson(json['customer'] ?? {}),
        items: (json['items'] as List?)?.map((item) => CartItem.fromJson(item as Map<String, dynamic>)).toList() ?? [],
        total: (json['total'] as num?)?.toDouble() ?? 0.0,
        shippingType: json['shippingType'] ?? 'Desconocido',
        date: DateTime.tryParse(json['date'] ?? DateTime.now().toIso8601String()) ?? DateTime.now(),
      );
}

// 🛠️ NUEVA CLASE: GESTOR DE PEDIDOS Y CLIENTES
class OrderManager {
  static const String _ordersKey = 'orders';
  static const String _fullNameKey = 'fullName';
  static const String _phoneKey = 'phone';
  static const String _streetKey = 'street';
  static const String _numberKey = 'number';
  static const String _neighborhoodKey = 'neighborhood';
  static const String _cityKey = 'city';
  static const String _stateKey = 'state';
  static const String _postalCodeKey = 'postalCode';
  static const String _emailKey = 'email';

  // Guarda un pedido, eliminando automáticamente los que tengan más de 6 meses
  static Future<void> saveOrder(Order order) async {
    final prefs = await SharedPreferences.getInstance();
    final ordersJsonList = prefs.getStringList(_ordersKey) ?? [];

    // Decodificar pedidos existentes
    final List<Order> existingOrders = [];
    for (String jsonString in ordersJsonList) {
      try {
        final jsonMap = jsonDecode(jsonString) as Map<String, dynamic>;
        existingOrders.add(Order.fromJson(jsonMap));
      } catch (e) {
        developer.log('⚠️ Pedido corrupto al cargar para guardar: $e');
      }
    }

    // Añadir el nuevo pedido
    existingOrders.add(order);

    // Filtrar: solo mantener pedidos de los últimos 6 meses
    final cutoffDate = DateTime.now().subtract(const Duration(days: 180)); // 6 meses
    final validOrders = existingOrders.where((o) => o.date.isAfter(cutoffDate)).toList();

    // Guardar de vuelta
    final ordersToSave = validOrders.map((o) => jsonEncode(o.toJson())).toList();
    await prefs.setStringList(_ordersKey, ordersToSave);
  }

  // Carga los pedidos, ordenados por fecha (más reciente primero)
  static Future<List<Order>> loadOrders() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final ordersJsonList = prefs.getStringList(_ordersKey) ?? [];
      final List<Order> validOrders = [];

      for (int i = 0; i < ordersJsonList.length; i++) {
        final jsonString = ordersJsonList[i];
        try {
          final jsonMap = jsonDecode(jsonString) as Map<String, dynamic>;
          final order = Order.fromJson(jsonMap);
          validOrders.add(order);
        } catch (e) {
          developer.log('⚠️ Pedido corrupto en índice $i: $e');
        }
      }

      // Ordenar por fecha (descendente)
      validOrders.sort((a, b) => b.date.compareTo(a.date));
      return validOrders;
    } catch (e) {
      developer.log('❌ Error crítico al cargar pedidos: $e');
      return [];
    }
  }

  // Guarda los datos del cliente
  static Future<void> saveCustomer(CustomerData customer) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_fullNameKey, customer.fullName);
    await prefs.setString(_phoneKey, customer.phone);
    await prefs.setString(_streetKey, customer.street);
    await prefs.setString(_numberKey, customer.number);
    await prefs.setString(_neighborhoodKey, customer.neighborhood);
    await prefs.setString(_cityKey, customer.city);
    await prefs.setString(_stateKey, customer.state);
    await prefs.setString(_postalCodeKey, customer.postalCode);
    await prefs.setString(_emailKey, customer.email);
  }

  // Carga los datos del cliente
  static Future<CustomerData?> loadCustomer() async {
    final prefs = await SharedPreferences.getInstance();
    final fullName = prefs.getString(_fullNameKey);
    if (fullName == null) return null;

    return CustomerData(
      fullName: fullName,
      phone: prefs.getString(_phoneKey) ?? '',
      email: prefs.getString(_emailKey) ?? '',
      street: prefs.getString(_streetKey) ?? '',
      number: prefs.getString(_numberKey) ?? '',
      neighborhood: prefs.getString(_neighborhoodKey) ?? '',
      city: prefs.getString(_cityKey) ?? '',
      state: prefs.getString(_stateKey) ?? '',
      postalCode: prefs.getString(_postalCodeKey) ?? '',
    );
  }
}

// PRODUCTOS — CAPILAR Y TRATAMIENTOS
List<Product> _capilarProducts = [
  Product(
    id: 1,
    name: "Shampoo Romero con Bergamota",
    description: "Shampoo estimulante de crecimiento hecho a base de romero, infusión herbal y bergamota.",
    price: 36.5,
    weight: 0.650,
    volume: "600 ml",
    imageUrl: "assets/images/capilar/shampoo_romero_con_bergamota.jpg",
  ),
  Product(
    id: 2,
    name: "Shampoo de Cola de Caballo",
    description: "Shampoo anti caída hecho a base de cola de caballo, colágeno y vitamina E.",
    price: 29.5,
    weight: 0.650,
    volume: "600 ml",
    imageUrl: "assets/images/capilar/shampoo_de_cola_de_caballo.jpg",
  ),
  Product(
    id: 3,
    name: "Shampoo de Miel y Keratina",
    description: "Shampoo de limpieza hecho a base de manzanilla, miel natural de abeja y keratina.",
    price: 29.5,
    weight: 0.650,
    volume: "600 ml",
    imageUrl: "assets/images/capilar/shampoo_de_miel_y_keratina.jpg",
  ),
  Product(
    id: 4,
    name: "Shampoo de Aceite de Coco",
    description: "Shampoo anti caspa hecho a base de aceite de coco, vitamina E y biotina.",
    price: 29.5,
    weight: 0.650,
    volume: "600 ml",
    imageUrl: "assets/images/capilar/shampoo_de_aceite_de_coco.jpg",
  ),
  Product(
    id: 5,
    name: "Shampoo Minoxidil para Caballero",
    description: "Shampoo de crecimiento hecho a base de minoxidil y bergamota.",
    price: 36.5,
    weight: 0.650,
    volume: "600 ml",
    imageUrl: "assets/images/capilar/shampoo_minoxidil_para_caballero.jpg",
  ),
  Product(
    id: 6,
    name: "Shampoo Minoxidil para Dama",
    description: "Shampoo de crecimiento hecho a base de minoxidil y bergamota.",
    price: 36.5,
    weight: 0.650,
    volume: "600 ml",
    imageUrl: "assets/images/capilar/shampoo_minoxidil_para_dama.jpg",
  ),
  Product(
    id: 7,
    name: "Shampoo Matizador Violeta",
    description: "Shampoo matizador para cabello rubio, platinado, blancos o grises.",
    price: 36.5,
    weight: 0.650,
    volume: "600 ml",
    imageUrl: "assets/images/capilar/shampoo_matizador_violeta.jpg",
  ),
  Product(
    id: 8,
    name: "Shampoo de Nutella Herbal",
    description: "Shampoo de hidratación y nutrición hecho a base de herbolaria mexicana, aceite de ricino, aceite de almendras y vitaminas.",
    price: 36.5,
    weight: 0.650,
    volume: "600 ml",
    imageUrl: "assets/images/capilar/shampoo_de_nutella_herbal.jpg",
  ),
  Product(
    id: 9,
    name: "Shampoo Rapunzel Active",
    description: "Shampoo de crecimiento hecho a base de herbolaria mexicana, minoxidil y colágeno.",
    price: 36.5,
    weight: 0.650,
    volume: "600 ml",
    imageUrl: "assets/images/capilar/shampoo_rapunzel_active.jpg",
  ),
  Product(
    id: 10,
    name: "Shampoo de Sangre de Drago",
    description: "Shampoo prevención caída con raíz de sangre de drago, herbolaria, cola de caballo y colágeno.",
    price: 36.5,
    weight: 0.650,
    volume: "600 ml",
    imageUrl: "assets/images/capilar/shampoo_de_sangre_de_drago.jpg",
  ),
  Product(
    id: 11,
    name: "Shampoo Herbal Mentol",
    description: "Shampoo antioxidante que ayuda a la oxigenación del cuero cabelludo, calmara, suavizara y curara problemas dérmicos.",
    price: 40,
    weight: 0.650,
    volume: "600 ml",
    imageUrl: "assets/images/capilar/shampoo_herbal_mentol.jpg",
  ),
  Product(
    id: 12,
    name: "Shampoo para Rizos Saludables",
    description: "Shampoo de hidratación y definición para rizos, hecho a base de aceites naturales adicionado con vitaminas.",
    price: 36.5,
    weight: 0.650,
    volume: "600 ml",
    imageUrl: "assets/images/capilar/shampoo_para_rizos_saludables.jpg",
  ),
  Product(
    id: 13,
    name: "Shampoo Adiós Piojitos para Niños",
    description: "Shampoo para eliminar la pediculosis hecho a base de aceite de árbol de neem y árbol de té.",
    price: 29.5,
    weight: 0.650,
    volume: "600 ml",
    imageUrl: "assets/images/capilar/shampoo_adios_piojitos_para_ninos.jpg",
  ),
  Product(
    id: 14,
    name: "Shampoo Kiddies para Niños",
    description: "Shampoo de prevención caída y eliminación de pediculosis con aceites, hierbas y vitaminas.",
    price: 36.5,
    weight: 0.650,
    volume: "600 ml",
    imageUrl: "assets/images/capilar/shampoo_kiddies_para_ninos.jpg",
  ),
  Product(
    id: 15,
    name: "Shampoo de Nenas Cola de Caballo",
    description: "Shampoo estimulante hecho a base de cola de caballo, colágeno y vitamina E.",
    price: 29.5,
    weight: 0.650,
    volume: "600 ml",
    imageUrl: "assets/images/capilar/shampoo_de_nenas_cola_de_caballo.jpg",
  ),
  Product(
    id: 16,
    name: "Tratamiento Keratina Sin Formol",
    description: "Tratamiento de alisado progresivo con keratina y libre de formol y siliconas.",
    price: 36.5,
    weight: 0.650,
    volume: "600 ml",
    imageUrl: "assets/images/capilar/tratamiento_keratina_sin_formol.jpg",
  ),
  Product(
    id: 17,
    name: "Tratamiento 3 Aceites Hidratante",
    description: "Mascarilla hidratante hecho a base de aceite de coco, aceite de almendras y aceite de ricino.",
    price: 40,
    weight: 0.650,
    volume: "600 ml",
    imageUrl: "assets/images/capilar/tratamiento_3_aceites_hidratante.jpg",
  ),
  Product(
    id: 18,
    name: "Tratamiento de Miel y Keratina",
    description: "Mascarilla para sellar y eliminar frizz, hecho a base de manzanilla, miel natural y keratina.",
    price: 40,
    weight: 0.650,
    volume: "600 ml",
    imageUrl: "assets/images/capilar/tratamiento_de_miel_y_keratina.jpg",
  ),
  Product(
    id: 19,
    name: "Tratamiento Colágeno Capilar",
    description: "Tratamiento de colágeno especial para cabellos rizados libre de siliconas.",
    price: 36.5,
    weight: 0.650,
    volume: "600 ml",
    imageUrl: "assets/images/capilar/tratamiento_colageno_capilar.jpg",
  ),
  Product(
    id: 20,
    name: "Tratamiento de Nutella Chocolaterapia",
    description: "Mascarilla hidratante y nutritiva hecho a base de cacao natural, aceite de coco, aceite de ricino y vitamina E.",
    price: 40,
    weight: 0.650,
    volume: "600 ml",
    imageUrl: "assets/images/capilar/tratamiento_de_nutella_chocolaterapia.jpg",
  ),
  Product(
    id: 21,
    name: "Mascarilla Matizadora Violeta",
    description: "Mascarilla matizadora para cabello rubio, platinado, blancos y grises.",
    price: 36.5,
    weight: 0.650,
    volume: "600 ml",
    imageUrl: "assets/images/capilar/mascarilla_matizadora_violeta.jpg",
  ),
  Product(
    id: 22,
    name: "Alaciado Japonés con Formol",
    description: "Alisante reparador antifrizz con solo 0.2% de formol, alacia hasta un 90%.",
    price: 750,
    weight: 1.100,
    volume: "1000 ml",
    imageUrl: "assets/images/capilar/alaciado_japones_con_formol.jpg",
  ),
  Product(
    id: 23,
    name: "Botox Capilar Regenerador",
    description: "Alisante regenerador con una bomba de vitaminas que rejuvenece el cabello y con solo 0.1% de formol.",
    price: 250,
    weight: 0.650,
    volume: "600 ml",
    imageUrl: "assets/images/capilar/botox_capilar_regenerador.jpg",
  ),
  Product(
    id: 24,
    name: "Shampoo Post-Alisado Profesional",
    description: "Shampoo para uso durante el alaciado y tratamientos de keratinas.",
    price: 55,
    weight: 0.650,
    volume: "600 ml",
    imageUrl: "assets/images/capilar/shampoo_post_alisado_profesional.jpg",
  ),
  Product(
    id: 25,
    name: "Termo Protector Profesional",
    description: "Termo protector natural con fórmula profesional que protege tu cabello del calor de planchas y secadoras.",
    price: 60,
    weight: 0.300,
    volume: "250 ml",
    imageUrl: "assets/images/capilar/termo_protector_profesional.jpg",
  ),
  Product(
    id: 26,
    name: "Tónico de Crecimiento",
    description: "Tónico natural de romero, cola de caballo y más herbolaria que estimulan el crecimiento del cabello.",
    price: 40,
    weight: 0.300,
    volume: "250 ml",
    imageUrl: "assets/images/capilar/tonico_de_crecimiento.jpg",
  ),
  Product(
    id: 27,
    name: "Repelente de Piojitos",
    description: "Repelente para la eliminación de pediculosis hecho a base de aceite de neem y árbol de té.",
    price: 40,
    weight: 0.300,
    volume: "250 ml",
    imageUrl: "assets/images/capilar/repelente_de_piojitos.jpg",
  ),
];

// PRODUCTOS — CUIDADO FACIAL Y PIEL
List<Product> _facialProducts = [
  Product(
    id: 101,
    name: "SÉRUM BARBER PRO",
    description: "SÉRUM HECHO A BASE DE MINOXIDIL Y ACEITES DE ALTA GAMA AUXILIAR EN EL CRECIMIENTO CAPILAR Y EN COMBATIR LA ALOPECIA.",
    price: 120.0,
    weight: 0.100,
    volume: "50ml",
    imageUrl: "assets/images/facial/serum_barber_pro.jpg",
  ),
  Product(
    id: 102,
    name: "SÉRUM FACIAL NOCTURNO",
    description: "SÉRUM FACIAL HECHO A BASE DE ÁLOE VERA, ÁCIDO HIALURÓNICO, COLÁGENO Y ELASTINA. UNA OPCION SUPER NATURAL.",
    price: 65.0,
    weight: 0.060,
    volume: "30ml",
    imageUrl: "assets/images/facial/serum_facial_nocturno.jpg",
  ),
  Product(
    id: 103,
    name: "PERFUMERÍA FINA \"INSPIRACIÓN\"",
    description: "PERFUME INSPIRACION DE LAS MEJORES MARCAS DEL MERCADO, CONCENTRACION DEL 20% EN 2 PRESENTACIONES",
    price: 50.0,
    weight: 0.100,
    volume: "50ml",
    imageUrl: "assets/images/facial/perfume_inspiracion.jpg",
  ),
  Product(
    id: 104,
    name: "AGUA MICELAR FRESH GLOW",
    description: "ELIMINA EL MAQUILLAJE Y LA SUCIEDAD CON UNA SOLA PASADA, DEJA TU PIEL SUPER LIMPIA Y SIN RESIDUOS GRASOS.",
    price: 50.0,
    weight: 0.300,
    volume: "250ml",
    imageUrl: "assets/images/facial/agua_micelar_fresh_glow.jpg",
  ),
  Product(
    id: 105,
    name: "AGUA DE ROSAS",
    description: "AGUA DE PÉTALOS DE ROSAS QUE AYUDA A UNIFICAR EL TONO DE LA PIEL, COMBATE LAS MANCHAS, HIDRATA Y SUAVIZA.",
    price: 40.0,
    weight: 0.300,
    volume: "250ml",
    imageUrl: "assets/images/facial/agua_de_rosas.jpg",
  ),
  Product(
    id: 106,
    name: "JABÓN EXFOLIANTE DE ARROZ",
    description: "JABÓN NEUTRO ESPUMOSO CON EXFOLIANTE NATURAL DE ARROZ Y PROPIEDADES BLANQUEADORAS.",
    price: 50.0,
    weight: 0.300,
    volume: "250ml",
    imageUrl: "assets/images/facial/jabon_exfoliante_arroz.jpg",
  ),
  Product(
    id: 107,
    name: "DESODORANTE PIEDRA ALUMBRE",
    description: "DESODORANTE NATURAL QUE POR SUS PROPIEDADES ASTRINGENTES PREVIENEN LAS IRRITACIONES Y LOS MALOS OLORES.",
    price: 40.0,
    weight: 0.300,
    volume: "250ml",
    imageUrl: "assets/images/facial/desodorante_piedra_alumbre.jpg",
  ),
  Product(
    id: 108,
    name: "REPELENTE DE ZANCUDOS",
    description: "REPELENTE DE ZANCUDOS HECHO A BASE DE CITRONELA Y EXTRACTOS NATURALES.",
    price: 0.0,
    weight: 0.300,
    volume: "250ml",
    imageUrl: "assets/images/facial/repelente_zancudos.jpg",
  ),
  Product(
    id: 109,
    name: "ACEITE DE COCO EXTRA VIRGEN",
    description: "ACEITE DE COCO EXTRA VIRGEN DE GRADO COSMETICO 100% NATURAL.",
    price: 35.0,
    weight: 0.070,
    volume: "60ml",
    imageUrl: "assets/images/facial/aceite_coco_extra_virgen.jpg",
  ),
  Product(
    id: 110,
    name: "JABÓN PARA CEJAS",
    description: "JABÓN PARA CEJAS HECHO CON ACEITES DE ALTA GAMA PARA LIMPIEZA E HIDRATACIÓN Y EL CORRECTO CRECIMIENTO DEL VELLO.",
    price: 30.0,
    weight: 0.040,
    volume: "30g",
    imageUrl: "assets/images/facial/jabon_para_cejas.jpg",
  ),
  Product(
    id: 111,
    name: "SÉRUM PARA PESTAÑAS",
    description: "SÉRUM PARA PESTAÑAS HECHO A BASE DE ACEITES DE ALTA GAMA PARA HIDRATACIÓN Y CORRECTO CRECIMIENTO DEL VELLO.",
    price: 35.0,
    weight: 0.020,
    volume: "10ml",
    imageUrl: "assets/images/facial/serum_para_pestanas.jpg",
  ),
  Product(
    id: 112,
    name: "JABÓN DE CARBON ACTIVADO",
    description: "JABÓN FACIAL Y CORPORAL PARA LIMPIEZA PROFUNDA Y LA ELIMINACIÓN DE GRASA Y SUCIEDAD.",
    price: 35.0,
    weight: 0.100,
    volume: "90g",
    imageUrl: "assets/images/facial/jabon_carbon_activado.jpg",
  ),
  Product(
    id: 113,
    name: "JABÓN DE ARROZ",
    description: "JABON FACIAL Y CORPORAL PARA LIMPIEZA, ELIMINA ARRUGAS LIGERAS Y AYUDA A CERRAR LOS POROS ABIERTOS.",
    price: 35.0,
    weight: 0.100,
    volume: "90g",
    imageUrl: "assets/images/facial/jabon_arroz.jpg",
  ),
  Product(
    id: 114,
    name: "JABÓN DE AVENA Y VAINILLA",
    description: "JABÓN FACIAL Y CORPORAL ASTRINGENTE AUXILIAR EN LA ELIMINACIÓN DE IMPERFECCIONES Y REGULA LA GRASA EN LA PIEL.",
    price: 35.0,
    weight: 0.100,
    volume: "90g",
    imageUrl: "assets/images/facial/jabon_avena_vainilla.jpg",
  ),
  Product(
    id: 115,
    name: "JABÓN DE MINOXIDIL Y BERGAMOTA",
    description: "JABÓN FACIAL AUXILIAR EN EL CRECIMIENTO DE BARBA Y BIGOTE CON MINOXIDIL AL 5%.",
    price: 35.0,
    weight: 0.100,
    volume: "90g",
    imageUrl: "assets/images/facial/jabon_minoxidil_bergamota.jpg",
  ),
  Product(
    id: 116,
    name: "JABÓN DE HIERBAS DÉRMICO",
    description: "JABÓN FACIAL Y CORPORAL ANTIOXIDANTE QUE AYUDA A LA OXIGENACIÓN DE LA PIEL, CALMARA, SUAVIZARA Y CURARA PROBLEMAS DÉRMICOS.",
    price: 35.0,
    weight: 0.100,
    volume: "90g",
    imageUrl: "assets/images/facial/jabon_hierbas_dermico.jpg",
  ),
];

// PRODUCTOS — GELES Y CREMAS
List<Product> _gelesProducts = [
  Product(
    id: 201,
    name: "CREMA VITAL-E",
    description: "CREMA HUMECTANTE PARA CARA Y CUERPO CON VITAMINA E",
    price: 40.0,
    weight: 0.300,
    volume: "250g",
    imageUrl: "assets/images/geles/crema_vital_e.jpg",
  ),
  Product(
    id: 202,
    name: "CREMA ROSITA ANTI-ACNÉ",
    description: "CREMA HUMECTANTE PARA CARA Y CUERPO PARA ELIMINACION Y PREVENCION DEL ACNÉ.",
    price: 40.0,
    weight: 0.300,
    volume: "250g",
    imageUrl: "assets/images/geles/crema_rosita_anti_acne.jpg",
  ),
  Product(
    id: 203,
    name: "CREMA EXFOLIANTE DE NUEZ",
    description: "CREMA EXFOLIANTE DE CUERPO CON EXFOLIANTE NATURAL DE NUEZ.",
    price: 40.0,
    weight: 0.300,
    volume: "250g",
    imageUrl: "assets/images/geles/crema_exfoliante_de_nuez.jpg",
  ),
  Product(
    id: 204,
    name: "CREMA SUAVE PIE",
    description: "CREMA RELAJANTE PARA PIES QUE DEJA SENSACIÓN DE SEDA Y UN RICO MENTOL.",
    price: 40.0,
    weight: 0.300,
    volume: "250g",
    imageUrl: "assets/images/geles/crema_suave_pie.jpg",
  ),
  Product(
    id: 205,
    name: "GEL CHUPA-PANZA",
    description: "GEL REDUCTIVO CON TROCITOS DE JENGIBRE Y SENSACIÓN DE FRIO Y CALIENTE.",
    price: 35.0,
    weight: 0.300,
    volume: "250g",
    imageUrl: "assets/images/geles/gel_chupa_panza.jpg",
  ),
  Product(
    id: 206,
    name: "GEL LIPOGEL",
    description: "GEL REDUCTIVO ESPECIAL PARA HACER EJERCICIO, SENSACIÓN DE FRIO Y CALIENTE.",
    price: 35.0,
    weight: 0.300,
    volume: "250g",
    imageUrl: "assets/images/geles/gel_lipogel.jpg",
  ),
  Product(
    id: 207,
    name: "GEL FACIAL ANTIARRUGAS",
    description: "GEL FACIAL ANTIARRUGAS ADICIONADO CON ACIDO HIALURONICO, COLAGENO Y ELASTINA.",
    price: 35.0,
    weight: 0.300,
    volume: "250g",
    imageUrl: "assets/images/geles/gel_facial_antiarrrugas.jpg",
  ),
  Product(
    id: 208,
    name: "GEL ANTI ESTRIAS",
    description: "GEL CORPORAL HIDRATANTE HECHO CON NUTRIENTES Y ACEITES ESCENCIALES PARA TU PIEL.",
    price: 35.0,
    weight: 0.300,
    volume: "250g",
    imageUrl: "assets/images/geles/gel_anti_estrias.jpg",
  ),
  Product(
    id: 209,
    name: "POMADA MARIHUANOL",
    description: "POMADA DE MARIHUANOL ESPECIAL PARA SANAR GOLPES Y TORCEDURAS.",
    price: 35.0,
    weight: 0.200,
    volume: "125g",
    imageUrl: "assets/images/geles/pomada_marihuanol.jpg",
  ),
  Product(
    id: 210,
    name: "POMADA PEYOTE",
    description: "POMADA DE PEYOTE ESPECIAL PARA SANAR GOLPES Y TORCEDURAS.",
    price: 35.0,
    weight: 0.200,
    volume: "125g",
    imageUrl: "assets/images/geles/pomada_peyote.jpg",
  ),
  Product(
    id: 211,
    name: "POMADA DE ARNICA CON DICLOFENACO Y NAPROXENO",
    description: "POMADA EN GEL DE ARNICA ESPECIAL PARA SANAR GOLPES Y TORCEDURAS ADICIONADA CON DICLOFENACO Y NAPROXENO.",
    price: 35.0,
    weight: 0.200,
    volume: "125g",
    imageUrl: "assets/images/geles/pomada_de_arnica_con_diclofenaco_y_naproxeno.jpg",
  ),
];

// PRODUCTOS — SALUD Y BIENESTAR
List<Product> _saludProducts = [
  Product(
    id: 301,
    name: "Cápsulas Chupa Panza",
    description: "Cápsulas de fibra 100% natural para acelerar la digestión y el metabolismo de forma más eficaz.",
    price: 50.0,
    weight: 0.100,
    volume: "30 caps.",
    imageUrl: "assets/images/salud/capsulas_chupa_panza.jpg",
  ),
  Product(
    id: 302,
    name: "Cápsulas de Fenogreco",
    description: "Cápsulas de fenogreco 100% natural, antioxidante y vitamínico, para colesterol, glucosa y presión arterial.",
    price: 50.0,
    weight: 0.100,
    volume: "30 caps.",
    imageUrl: "assets/images/salud/capsulas_de_fenogreco.jpg",
  ),
  Product(
    id: 303,
    name: "Cápsulas Me Vale Madre",
    description: "Cápsulas auxiliares para relajación, hechas con ingredientes 100% naturales.",
    price: 50.0,
    weight: 0.100,
    volume: "30 caps.",
    imageUrl: "assets/images/salud/capsulas_me_vale_madre.jpg",
  ),
  Product(
    id: 304,
    name: "Cápsulas de Ajo Negro",
    description: "Cápsulas antioxidantes de ajo negro 100% natural auxiliares para problemas de colesterol, diabetes y presión arterial.",
    price: 50.0,
    weight: 0.100,
    volume: "30 caps.",
    imageUrl: "assets/images/salud/capsulas_de_ajo_negro.jpg",
  ),
  Product(
    id: 305,
    name: "Cápsulas Ovario Fértil",
    description: "Cápsulas especiales para la mujer, auxiliar en trastornos menstruales, hemorragias y esterilidad.",
    price: 50.0,
    weight: 0.100,
    volume: "30 caps.",
    imageUrl: "assets/images/salud/capsulas_ovario_fertil.jpg",
  ),
  Product(
    id: 306,
    name: "Vino Ovario Fértil",
    description: "Tónico para mujeres, auxiliar en trastornos menstruales, hemorragias y esterilidad.",
    price: 80.0,
    weight: 1.200,
    volume: "1 litro",
    imageUrl: "assets/images/salud/vino_ovario_fertil.jpg",
  ),
  Product(
    id: 307,
    name: "Vino Riñones de Vida",
    description: "Tónico especial para limpiar los riñones y mantenerlos sanos siempre, hecho con ingredientes 100% naturales.",
    price: 80.0,
    weight: 1.200,
    volume: "1 litro",
    imageUrl: "assets/images/salud/vino_rinones_de_vida.jpg",
  ),
  Product(
    id: 308,
    name: "Colágeno Hidrolizado",
    description: "Suplemento alimenticio de colágeno hidrolizado reforzado con ácido hialurónico y omegas 3 y 6.",
    price: 320.0,
    weight: 1.300,
    volume: "1.2 kg",
    imageUrl: "assets/images/salud/colageno_hidrolizado.jpg",
  ),
  Product(
    id: 309,
    name: "Fibra Chupa Panza",
    description: "Fibra 100% natural para desinflamar el abdomen también para reducir abdomen y tallas, grasa y celulitis.",
    price: 150.0,
    weight: 0.600,
    volume: "1/2 kg",
    imageUrl: "assets/images/salud/fibra_chupa_panza.jpg",
  ),
  Product(
    id: 310,
    name: "Aceite Natural Antiestrés",
    description: "Aceite 100% natural para combatir la tensión nerviosa, irritabilidad y dificultad para conciliar el sueño.",
    price: 150.0,
    weight: 0.050,
    volume: "30 ml",
    imageUrl: "assets/images/salud/aceite_natural_antiestres.jpg",
  ),
];

// PRODUCTOS — LIMPIEZA
List<Product> _limpiezaProducts = [
  Product(
    id: 401,
    name: "Cloro Concentrado",
    description: "1 litro rinde para hacer 5 litros de solución. Limpieza y desinfección eficaz con mayor rendimiento.",
    price: 35.0,
    weight: 1.100,
    volume: "1 litro",
    imageUrl: "assets/images/limpieza/cloro_concentrado_1l.jpg",
  ),
  Product(
    id: 402,
    name: "Cloro Concentrado (20L)",
    description: "20 litros de cloro desinfectante (producto terminado).",
    price: 200.0,
    weight: 21.500,
    volume: "20 litros",
    imageUrl: "assets/images/limpieza/cloro_concentrado_20l.jpg",
  ),
  Product(
    id: 403,
    name: "Pinol Concentrado",
    description: "1 litro rinde para hacer 5 litros de solución. Limpieza eficaz con un aroma duradero.",
    price: 50.0,
    weight: 1.100,
    volume: "1 litro",
    imageUrl: "assets/images/limpieza/pinol_concentrado_1l.jpg",
  ),
  Product(
    id: 404,
    name: "Pinol Concentrado (20L)",
    description: "20 litros de limpia pisos tipo pinol muy eficaz (producto terminado).",
    price: 200.0,
    weight: 21.500,
    volume: "20 litros",
    imageUrl: "assets/images/limpieza/pinol_concentrado_20l.jpg",
  ),
  Product(
    id: 405,
    name: "Fabuloso Concentrado",
    description: "1 litro rinde para hacer 5 litros de solución. Limpieza profunda y aroma fresco que dura.",
    price: 50.0,
    weight: 1.100,
    volume: "1 litro",
    imageUrl: "assets/images/limpieza/fabuloso_concentrado_1l.jpg",
  ),
  Product(
    id: 406,
    name: "Fabuloso Concentrado (20L)",
    description: "20 litros de limpiador multiusos con aroma duradero (producto terminado).",
    price: 200.0,
    weight: 21.500,
    volume: "20 litros",
    imageUrl: "assets/images/limpieza/fabuloso_concentrado_20l.jpg",
  ),
  Product(
    id: 407,
    name: "Desengrasante de Alta Potencia",
    description: "Elimina la grasa más rebelde y deja tus superficies limpias y sin residuos. ¡Eficacia garantizada en cada uso!",
    price: 35.0,
    weight: 1.100,
    volume: "1 litro",
    imageUrl: "assets/images/limpieza/desengrasante_1l.jpg",
  ),
  Product(
    id: 408,
    name: "Desengrasante de Alta Potencia (20L)",
    description: "Elimina la grasa más rebelde y deja tus superficies limpias y sin residuos. ¡Eficacia garantizada en cada uso!",
    price: 500.0,
    weight: 21.500,
    volume: "20 litros",
    imageUrl: "assets/images/limpieza/desengrasante_20l.jpg",
  ),
  Product(
    id: 409,
    name: "Sarricida",
    description: "Eficaz contra bacterias y gérmenes. Elimina contaminantes y protege tu hogar con una limpieza profunda y segura.",
    price: 35.0,
    weight: 1.100,
    volume: "1 litro",
    imageUrl: "assets/images/limpieza/sarricida_1l.jpg",
  ),
  Product(
    id: 410,
    name: "Sarricida (20L)",
    description: "Eficaz contra bacterias y gérmenes. Elimina contaminantes y protege tu hogar con una limpieza profunda y segura.",
    price: 500.0,
    weight: 21.500,
    volume: "20 litros",
    imageUrl: "assets/images/limpieza/sarricida_20l.jpg",
  ),
  Product(
    id: 411,
    name: "Atomizador de Uso Rudo",
    description: "Ideal para trabajos intensos, resistente y eficaz. Aplicación rápida y duradera para la limpieza más exigente.",
    price: 15.0,
    weight: 0.100,
    volume: "1 pieza",
    imageUrl: "assets/images/limpieza/atomizador.jpg",
  ),
];

// PRODUCTOS — OFERTA DIARIA (SOLO UNO)
List<Product> _dailyOfferProducts = [
  Product(
    id: 501,
    name: "¡OFERTA DIARIA!",
    description: "¡Aprovecha nuestra promoción del día! Pregunta por el producto en oferta hoy. ¡Solo por 24 horas!",
    price: 0.0,
    weight: 0.0,
    volume: "Varía",
    imageUrl: "assets/images/ofertas/oferta_diaria.jpg",
  ),
];

// PÁGINA DE CATÁLOGO — VERSIÓN MEJORADA
class CatalogPage extends StatelessWidget {
  final String title;
  final List<Product> products;
  final Function(Product) onAddToCart;

  const CatalogPage({
    super.key,
    required this.title,
    required this.products,
    required this.onAddToCart,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back),
        ),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: products.length,
        itemBuilder: (context, index) {
          final product = products[index];
          return _buildProductCard(product, onAddToCart);
        },
      ),
    );
  }

  Widget _buildProductCard(Product product, Function(Product) onAddToCart) {
    return Card(
      margin: const EdgeInsets.only(bottom: 24),
      elevation: 6,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            child: AspectRatio(
              aspectRatio: 2 / 3,
              child: Image.asset(
                product.imageUrl,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    color: Colors.grey[300],
                    child: const Center(
                      child: Icon(Icons.broken_image, color: Colors.grey),
                    ),
                  );
                },
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 17,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  product.description,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF666666),
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Icon(Icons.balance, size: 16, color: Colors.grey),
                    const SizedBox(width: 6),
                    Text(
                      '${product.weight} kg',
                      style: const TextStyle(fontSize: 13, color: Colors.grey),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  '\$${product.price.toStringAsFixed(2)} MXN',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.orange,
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () => onAddToCart(product),
                    icon: const Icon(Icons.add_shopping_cart, size: 20),
                    label: const Text('Agregar al Carrito'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// 🎁 NUEVA PÁGINA DE OFERTAS
class OffersPage extends StatelessWidget {
  const OffersPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ofertas Especiales'),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _dailyOfferProducts.length,
        itemBuilder: (context, index) {
          final product = _dailyOfferProducts[index];
          return _buildProductCard(product, context);
        },
      ),
    );
  }

  Widget _buildProductCard(Product product, BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 24),
      elevation: 6,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            child: AspectRatio(
              aspectRatio: 2 / 3,
              child: Image.asset(
                product.imageUrl,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    color: Colors.grey[300],
                    child: const Center(
                      child: Icon(Icons.broken_image, color: Colors.grey),
                    ),
                  );
                },
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 17,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  product.description,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF666666),
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  '\$${product.price.toStringAsFixed(2)} MXN',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.orange,
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      _showQuantityDialog(context, product);
                    },
                    icon: const Icon(Icons.add_shopping_cart, size: 20),
                    label: const Text('Agregar al Carrito'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showQuantityDialog(BuildContext context, Product product) {
    int quantity = 1;
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('¿Cuántas piezas?', style: TextStyle(fontWeight: FontWeight.bold)),
          content: StatefulBuilder(
            builder: (BuildContext dialogContext, StateSetter setState) {
              return Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                      decoration: BoxDecoration(
                        color: Colors.grey[50],
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.orange.withOpacity(0.1),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          Material(
                            color: Colors.transparent,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(50),
                              onTap: () {
                                if (quantity > 1) {
                                  setState(() => quantity--);
                                }
                              },
                              child: Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: Colors.orange[100],
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.remove, color: Colors.orange, size: 24),
                              ),
                            ),
                          ),
                          Text(
                            '$quantity',
                            style: const TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.bold,
                              color: Colors.black,
                            ),
                          ),
                          Material(
                            color: Colors.transparent,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(50),
                              onTap: () {
                                setState(() => quantity++);
                              },
                              child: Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: Colors.orange[100],
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.add, color: Colors.orange, size: 24),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar', style: TextStyle(color: Colors.grey, fontSize: 14)),
            ),
            SizedBox(
              width: 120,
              child: ElevatedButton(
                onPressed: () {
                  if (quantity < 1) {
                    Fluttertoast.showToast(msg: 'La cantidad debe ser al menos 1');
                    return;
                  }
                  Navigator.pop(context);
                  _addToCart(context, product, quantity);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange[800],
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                child: const Text('Agregar', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        );
      },
    );
  }

  void _addToCart(BuildContext context, Product product, int quantity) {
    final state = context.findAncestorStateOfType<_HomePageState>();
    if (state != null) {
      state._addToCart(product, quantity);
    } else {
      final existingIndex = AppData.cart.indexWhere((item) => item.product.id == product.id);
      if (existingIndex >= 0) {
        AppData.cart[existingIndex].quantity += quantity;
      } else {
        AppData.cart.add(CartItem(product: product, quantity: quantity));
      }
      Fluttertoast.showToast(msg: '✓ Agregado al carrito');
    }
  }
}

// 👤 PÁGINA DE PERFIL — CON SECCIÓN DE PEDIDOS
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mi Perfil')),
      body: FutureBuilder<CustomerData?>(
        future: OrderManager.loadCustomer(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final customer = snapshot.data;
          return SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (customer != null) ...[
                    _buildSectionHeader('👤 Datos Personales'),
                    _buildProfileCard(customer),
                    const SizedBox(height: 32),
                  ],
                  _buildSectionHeader('📦 Últimos Pedidos'),
                  const SizedBox(height: 12),
                  FutureBuilder<List<Order>>(
                    future: OrderManager.loadOrders().timeout(const Duration(seconds: 5), onTimeout: () => []),
                    builder: (context, orderSnapshot) {
                      if (orderSnapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (orderSnapshot.hasError) {
                        return const Text('Error al cargar pedidos', style: TextStyle(color: Colors.red));
                      }
                      final orders = orderSnapshot.data ?? [];
                      if (orders.isEmpty) {
                        return Container(
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: Colors.grey[50],
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Text(
                            'No tienes pedidos aún',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.grey, fontSize: 14),
                          ),
                        );
                      }
                      return SizedBox(
                        height: 250,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          itemCount: orders.length > 3 ? 3 : orders.length,
                          itemBuilder: (context, index) {
                            final order = orders[index];
                            return Padding(
                              padding: const EdgeInsets.only(right: 16),
                              child: SizedBox(
                                width: 160,
                                child: Card(
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                  child: Padding(
                                    padding: const EdgeInsets.all(10),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'Pedido #${order.id.substring(order.id.length - 6)}',
                                              style: const TextStyle(fontWeight: FontWeight.bold),
                                            ),
                                            Text(
                                              '\$${order.total.toStringAsFixed(2)}',
                                              style: const TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.bold,
                                                color: Colors.orange,
                                              ),
                                            ),
                                            Text(
                                              order.date.toString().split(' ')[0],
                                              style: const TextStyle(fontSize: 10, color: Colors.grey),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              'Envío: ${order.shippingType}',
                                              style: const TextStyle(fontSize: 10),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ],
                                        ),
                                        Align(
                                          alignment: Alignment.center,
                                          child: ElevatedButton(
                                            onPressed: () {
                                              _showOrderDetails(context, order);
                                            },
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: Colors.orange[100],
                                              foregroundColor: Colors.orange[900],
                                              shape: RoundedRectangleBorder(
                                                borderRadius: BorderRadius.circular(8),
                                              ),
                                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                            ),
                                            child: const Text('Ver Detalles', style: TextStyle(fontSize: 10)),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 32),
                  if (customer == null)
                    Center(
                      child: Column(
                        children: [
                          const Icon(Icons.person_off, size: 60, color: Colors.grey),
                          const SizedBox(height: 16),
                          const Text(
                            'No has realizado ningún pedido',
                            style: TextStyle(fontSize: 16, color: Colors.grey),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 24),
                          ElevatedButton(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (context) => const HomePage()),
                              );
                            },
                            child: const Text('Ir a Inicio'),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Colors.orange, width: 2)),
      ),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Colors.orange,
        ),
      ),
    );
  }

  Widget _buildProfileCard(CustomerData customer) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              customer.fullName,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            _buildProfileRow('📱 Teléfono:', customer.phone),
            _buildProfileRow('✉️ Email:', customer.email),
            _buildProfileRow('🏠 Dirección:', '${customer.street} #${customer.number}'),
            _buildProfileRow('🏘️ Colonia:', customer.neighborhood),
            _buildProfileRow('🏙️ Ciudad:', customer.city),
            _buildProfileRow('🗺️ Estado:', customer.state),
            _buildProfileRow('📮 CP:', customer.postalCode),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 120,
            child: Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  void _showOrderDetails(BuildContext context, Order order) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Pedido #${order.id.substring(order.id.length - 6)}'),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildDetailRow('Cliente:', order.customer.fullName),
                _buildDetailRow('Total:', '\$${order.total.toStringAsFixed(2)} MXN'),
                _buildDetailRow('Envío:', order.shippingType),
                _buildDetailRow('Fecha:', order.date.toString().split(' ')[0]),
                const Divider(),
                const Text('Productos:', style: TextStyle(fontWeight: FontWeight.bold)),
                ...order.items.map((item) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            '${item.product.name} x${item.quantity}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Text('\$${(item.product.price * item.quantity).toStringAsFixed(2)}'),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cerrar'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Text('$label ', style: const TextStyle(fontWeight: FontWeight.bold)),
          Text(value),
        ],
      ),
    );
  }
}