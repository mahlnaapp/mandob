// lib/main.dart (تطبيق التاجر الموحد)
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:geolocator/geolocator.dart';
import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart' as appwrite_models;
import 'package:uuid/uuid.dart';
import 'package:geocoding/geocoding.dart' as geo;
import 'package:url_launcher/url_launcher.dart';

// --------------------------------------------------------------------------
// 1. إعدادات وخدمات Appwrite
// هام: استبدل هذه القيم بقيم مشروعك الفعلية من لوحة تحكم Appwrite
// --------------------------------------------------------------------------
const String appwriteProjectId =
    '6887ee78000e74d711f1'; // معرف مشروع Appwrite الخاص بك
const String appwriteEndpoint =
    'https://fra.cloud.appwrite.io/v1'; // نقطة نهاية Appwrite الخاصة بك

class AppwriteService {
  static late Client client;
  static late Account account;
  static late Databases databases;

  static void init() {
    client = Client()
        .setEndpoint(appwriteEndpoint)
        .setProject(appwriteProjectId);
    account = Account(client);
    databases = Databases(client);
  }
}

// --------------------------------------------------------------------------
// 2. مزودات البيانات (Providers)
// --------------------------------------------------------------------------
class UserSessionProvider with ChangeNotifier {
  late String _userId;
  final Uuid _uuid = Uuid();

  UserSessionProvider() {
    _userId = _uuid.v4(); // توليد معرف فريد للدورة
    debugPrint('Generated User ID for session: $_userId');
  }

  String get userId => _userId;
}

// --------------------------------------------------------------------------
// 3. نماذج البيانات (Data Models)
// --------------------------------------------------------------------------
class Store {
  final String id;
  final String name;
  final String imageUrl;
  final String description;
  final double latitude;
  final double longitude;
  bool isOpen; // يمكن تغييرها
  double? distance; // للمسافة في تطبيق الزبون، لا يستخدم هنا بشكل مباشر

  Store({
    required this.id,
    required this.name,
    required this.imageUrl,
    required this.description,
    required this.latitude,
    required this.longitude,
    required this.isOpen,
    this.distance,
  });

  factory Store.fromMap(Map<String, dynamic> map) {
    return Store(
      id: map['\$id'],
      name: map['name'] ?? 'متجر غير معروف',
      imageUrl:
          map['imageUrl'] ??
          'https://placehold.co/150x150/cccccc/000000?text=متجر',
      description: map['description'] ?? '',
      latitude: (map['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (map['longitude'] as num?)?.toDouble() ?? 0.0,
      isOpen: map['isOpen'] ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'imageUrl': imageUrl,
      'description': description,
      'latitude': latitude,
      'longitude': longitude,
      'isOpen': isOpen,
    };
  }
}

class Product {
  final String id;
  String name;
  String description;
  double price;
  String imageUrl;
  final String storeId;
  bool isAvailable; // يمكن تغييرها
  String categoryId; // معرف التصنيف

  Product({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.imageUrl,
    required this.storeId,
    required this.isAvailable,
    required this.categoryId,
  });

  factory Product.fromMap(Map<String, dynamic> map) {
    return Product(
      id: map['\$id'],
      name: map['name'] ?? 'منتج غير معروف',
      description: map['description'] ?? '',
      price: (map['price'] as num?)?.toDouble() ?? 0.0,
      imageUrl:
          map['imageUrl'] ??
          'https://placehold.co/100x100/cccccc/000000?text=منتج',
      storeId: map['storeId'] ?? '',
      isAvailable: map['isAvailable'] ?? false,
      categoryId: map['categoryId'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'description': description,
      'price': price,
      'imageUrl': imageUrl,
      'storeId': storeId,
      'isAvailable': isAvailable,
      'categoryId': categoryId,
    };
  }
}

class Category {
  final String id;
  final String name;
  final String imageUrl;

  Category({
    required this.id,
    required this.name,
    this.imageUrl = 'https://placehold.co/50x50/cccccc/000000?text=صنف',
  });

  factory Category.fromMap(Map<String, dynamic> map) {
    return Category(
      id: map['\$id'],
      name: map['name'] ?? 'صنف غير معروف',
      imageUrl:
          map['imageUrl'] ??
          'https://placehold.co/50x50/cccccc/000000?text=صنف',
    );
  }
}

class Order {
  final String id;
  final String userId;
  final String storeId;
  final DateTime orderDate;
  final double totalAmount;
  String status; // يمكن تغييرها
  final String paymentMethod;
  final String deliveryAddress;
  final String customerName;
  final String customerPhone;
  final String customerLocation;
  final String? notes;
  late List<OrderItem> items;

  Order({
    required this.id,
    required this.userId,
    required this.storeId,
    required this.orderDate,
    required this.totalAmount,
    required this.status,
    required this.paymentMethod,
    required this.deliveryAddress,
    required this.customerName,
    required this.customerPhone,
    required this.customerLocation,
    this.notes,
    List<OrderItem>? items,
  }) : items = items ?? [];

  factory Order.fromMap(Map<String, dynamic> map) {
    return Order(
      id: map['\$id'],
      userId: map['userId'] ?? 'غير معروف',
      storeId: map['storeId'] ?? 'غير معروف',
      orderDate: DateTime.parse(map['orderDate']),
      totalAmount: (map['totalAmount'] as num?)?.toDouble() ?? 0.0,
      status: map['status'] ?? 'قيد الانتظار',
      paymentMethod: map['paymentMethod'] ?? 'غير معروف',
      deliveryAddress: map['deliveryAddress'] ?? 'عنوان غير معروف',
      customerName: map['customerName'] ?? 'غير متوفر',
      customerPhone: map['customerPhone'] ?? 'غير متوفر',
      customerLocation: map['customerLocation'] ?? 'غير متوفر',
      notes: map['notes'],
      items: [],
    );
  }
}

class OrderItem {
  final String id;
  final String orderId;
  final String productId;
  final String productName;
  final double priceAtOrder;
  final int quantity;
  final String imageUrl;

  OrderItem({
    required this.id,
    required this.orderId,
    required this.productId,
    required this.productName,
    required this.priceAtOrder,
    required this.quantity,
    required this.imageUrl,
  });

  factory OrderItem.fromMap(Map<String, dynamic> map) {
    return OrderItem(
      id: map['\$id'],
      orderId: map['orderId'] ?? 'غير معروف',
      productId: map['productId'] ?? 'غير معروف',
      productName: map['productName'] ?? 'منتج غير معروف',
      priceAtOrder: (map['priceAtOrder'] as num?)?.toDouble() ?? 0.0,
      quantity: (map['quantity'] as num?)?.toInt() ?? 0,
      imageUrl:
          map['imageUrl'] ??
          'https://placehold.co/100x100/cccccc/000000?text=منتج',
    );
  }
}

// --------------------------------------------------------------------------
// 4. نقطة دخول التطبيق
// --------------------------------------------------------------------------
void main() {
  AppwriteService.init(); // تهيئة خدمات Appwrite

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (context) => UserSessionProvider()),
      ],
      child: const MerchantApp(),
    ),
  );
}

class MerchantApp extends StatelessWidget {
  const MerchantApp({super.key});

  @override
  Widget build(BuildContext context) {
    // هام جداً: استبدل هذا المعرف بمعرف المتجر الفعلي الخاص بك من Appwrite
    // هذا معرف افتراضي لأغراض الاختبار.
    const String merchantStoreId =
        '688807430004ebd94ef7'; // <--- تم تحديث هذا المعرف

    return MaterialApp(
      title: 'تطبيق التاجر',
      theme: ThemeData(
        primaryColor: Colors.deepPurple,
        primaryColorDark: Colors.deepPurple.shade700,
        primaryColorLight: Colors.deepPurple.shade100,
        colorScheme: ColorScheme.fromSwatch(primarySwatch: Colors.deepPurple)
            .copyWith(
              secondary: Colors.amber,
              surface: Colors.white,
              onSurface: Colors.black87,
              error: Colors.red.shade700,
            ),
        visualDensity: VisualDensity.adaptivePlatformDensity,
        fontFamily: 'Roboto', // يمكن إضافة خط عربي مخصص هنا
        appBarTheme: AppBarTheme(
          backgroundColor: Colors.deepPurple,
          foregroundColor: Colors.white,
          elevation: 6,
          centerTitle: true,
          titleTextStyle: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        cardTheme: CardThemeData(
          elevation: 12,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22.0),
          ),
          margin: const EdgeInsets.symmetric(vertical: 12.0, horizontal: 18.0),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.deepPurple,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 35, vertical: 18),
            textStyle: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            elevation: 8,
            shadowColor: Colors.black.withAlpha((255 * 0.4).round()),
          ),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            foregroundColor: Colors.deepPurple,
            textStyle: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.deepPurple.shade50.withAlpha(
            (255 * 0.5).round(),
          ), // تم التعديل هنا
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(15),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(15),
            borderSide: const BorderSide(color: Colors.deepPurple, width: 2),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(15),
            borderSide: BorderSide.none,
          ),
          contentPadding: const EdgeInsets.symmetric(
            vertical: 18,
            horizontal: 20,
          ),
          labelStyle: TextStyle(color: Colors.grey.shade700, fontSize: 16),
          hintStyle: TextStyle(color: Colors.grey.shade500, fontSize: 16),
        ),
      ),
      home: MerchantNavigationScreen(merchantStoreId: merchantStoreId),
    );
  }
}

// --------------------------------------------------------------------------
// 5. شاشة التنقل الرئيسية للتاجر (MerchantNavigationScreen)
// --------------------------------------------------------------------------
class MerchantNavigationScreen extends StatefulWidget {
  final String merchantStoreId;

  const MerchantNavigationScreen({super.key, required this.merchantStoreId});

  @override
  State<MerchantNavigationScreen> createState() =>
      _MerchantNavigationScreenState();
}

class _MerchantNavigationScreenState extends State<MerchantNavigationScreen> {
  int _selectedIndex = 0;
  late List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    _pages = [
      MerchantHomeScreen(merchantStoreId: widget.merchantStoreId),
      MerchantOrdersScreen(merchantStoreId: widget.merchantStoreId),
      EditProductListScreen(merchantStoreId: widget.merchantStoreId),
      MerchantStoreDetailsScreen(merchantStoreId: widget.merchantStoreId),
      AnalyticsScreen(merchantStoreId: widget.merchantStoreId),
    ];
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _selectedIndex, children: _pages),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Theme.of(context).primaryColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(25)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha((255 * 0.4).round()),
              spreadRadius: 4,
              blurRadius: 20,
              offset: const Offset(0, -8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(25)),
          child: BottomNavigationBar(
            items: const <BottomNavigationBarItem>[
              BottomNavigationBarItem(
                icon: Icon(Icons.home),
                label: 'الرئيسية',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.assignment),
                label: 'الطلبات',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.inventory_2),
                label: 'المنتجات',
              ),
              BottomNavigationBarItem(icon: Icon(Icons.store), label: 'المتجر'),
              BottomNavigationBarItem(
                icon: Icon(Icons.analytics),
                label: 'الإحصائيات',
              ),
            ],
            currentIndex: _selectedIndex,
            selectedItemColor: Theme.of(context).colorScheme.secondary,
            unselectedItemColor: Colors.white70,
            onTap: _onItemTapped,
            backgroundColor: Colors.transparent,
            type: BottomNavigationBarType.fixed,
            selectedLabelStyle: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
            unselectedLabelStyle: const TextStyle(
              fontWeight: FontWeight.normal,
              fontSize: 12,
            ),
            showUnselectedLabels: true,
            elevation: 0,
          ),
        ),
      ),
    );
  }
}

// --------------------------------------------------------------------------
// 6. الشاشة الرئيسية للتاجر (MerchantHomeScreen)
// --------------------------------------------------------------------------
class MerchantHomeScreen extends StatefulWidget {
  final String merchantStoreId;

  const MerchantHomeScreen({super.key, required this.merchantStoreId});

  @override
  State<MerchantHomeScreen> createState() => _MerchantHomeScreenState();
}

class _MerchantHomeScreenState extends State<MerchantHomeScreen> {
  Store? _currentStore;
  bool _isLoadingStoreStatus = false;

  @override
  void initState() {
    super.initState();
    _fetchStoreStatus();
  }

  Future<void> _fetchStoreStatus() async {
    setState(() {
      _isLoadingStoreStatus = true;
    });
    try {
      final appwrite_models.Document storeDoc = await AppwriteService.databases
          .getDocument(
            databaseId: 'mahllnadb',
            collectionId: 'Stores',
            documentId: widget.merchantStoreId,
          );
      setState(() {
        _currentStore = Store.fromMap(storeDoc.data);
      });
    } on AppwriteException catch (e) {
      debugPrint('Error fetching store status: ${e.message}');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ في جلب حالة المتجر: ${e.message}')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingStoreStatus = false;
        });
      }
    }
  }

  Future<void> _toggleStoreStatus(bool newValue) async {
    if (_currentStore == null) return;

    setState(() {
      _isLoadingStoreStatus = true;
    });

    try {
      await AppwriteService.databases.updateDocument(
        databaseId: 'mahllnadb',
        collectionId: 'Stores',
        documentId: widget.merchantStoreId,
        data: {'isOpen': newValue},
        permissions: [
          Permission.read(Role.any()),
          Permission.update(
            Role.any(),
          ), // تم التعديل هنا للسماح لأي شخص بالتحديث
        ],
      );
      setState(() {
        _currentStore!.isOpen = newValue;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'تم تحديث حالة المتجر إلى: ${newValue ? 'مفتوح' : 'مغلق'}',
            ),
          ),
        );
      }
    } on AppwriteException catch (e) {
      debugPrint('Error updating store status: ${e.message}');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ في تحديث حالة المتجر: ${e.message}')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingStoreStatus = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('لوحة تحكم التاجر'), centerTitle: true),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              elevation: 8,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'حالة المتجر:',
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        _isLoadingStoreStatus
                            ? const CircularProgressIndicator()
                            : Text(
                                _currentStore?.isOpen == true
                                    ? 'مفتوح حالياً'
                                    : 'مغلق حالياً',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: _currentStore?.isOpen == true
                                      ? Colors.green.shade700
                                      : Colors.red.shade700,
                                ),
                              ),
                      ],
                    ),
                    _isLoadingStoreStatus
                        ? const CircularProgressIndicator()
                        : Switch(
                            value: _currentStore?.isOpen ?? false,
                            onChanged: _toggleStoreStatus,
                            activeColor: Colors.green.shade700,
                            inactiveTrackColor: Colors.red.shade200,
                            inactiveThumbColor: Colors.red.shade700,
                          ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 30),
            Expanded(
              child: GridView.count(
                crossAxisCount: 2,
                crossAxisSpacing: 20,
                mainAxisSpacing: 20,
                children: [
                  _buildFeatureCard(
                    context,
                    icon: Icons.add_shopping_cart,
                    title: 'إضافة منتج',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => AddProductScreen(
                            merchantStoreId: widget.merchantStoreId,
                          ),
                        ),
                      );
                    },
                  ),
                  _buildFeatureCard(
                    context,
                    icon: Icons.edit_note,
                    title: 'تعديل المنتجات',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => EditProductListScreen(
                            merchantStoreId: widget.merchantStoreId,
                          ),
                        ),
                      );
                    },
                  ),
                  _buildFeatureCard(
                    context,
                    icon: Icons.store_mall_directory,
                    title: 'تعديل المتجر',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => MerchantStoreDetailsScreen(
                            merchantStoreId: widget.merchantStoreId,
                          ),
                        ),
                      );
                    },
                  ),
                  _buildFeatureCard(
                    context,
                    icon: Icons.assignment,
                    title: 'عرض الطلبات',
                    onTap: () {
                      // Navigate to orders tab
                      (context
                              .findAncestorStateOfType<
                                _MerchantNavigationScreenState
                              >())
                          ?._onItemTapped(1);
                    },
                  ),
                  _buildFeatureCard(
                    context,
                    icon: Icons.analytics,
                    title: 'الإحصائيات والدفعات',
                    onTap: () {
                      // Navigate to analytics tab
                      (context
                              .findAncestorStateOfType<
                                _MerchantNavigationScreenState
                              >())
                          ?._onItemTapped(4);
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFeatureCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 8,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: InkWell(
        borderRadius: BorderRadius.circular(15),
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 60, color: Theme.of(context).primaryColor),
            const SizedBox(height: 10),
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }
}

// --------------------------------------------------------------------------
// 7. صفحة إضافة منتج (AddProductScreen)
// --------------------------------------------------------------------------
class AddProductScreen extends StatefulWidget {
  final String merchantStoreId;

  const AddProductScreen({super.key, required this.merchantStoreId});

  @override
  State<AddProductScreen> createState() => _AddProductScreenState();
}

class _AddProductScreenState extends State<AddProductScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  final TextEditingController _imageUrlController = TextEditingController();
  String? _selectedCategoryId;
  List<Category> _categories = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _fetchCategories();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _imageUrlController.dispose();
    super.dispose();
  }

  Future<void> _fetchCategories() async {
    setState(() {
      _isLoading = true;
    });
    try {
      final appwrite_models.DocumentList response = await AppwriteService
          .databases
          .listDocuments(databaseId: 'mahllnadb', collectionId: 'categories');
      setState(() {
        _categories = response.documents
            .map((doc) => Category.fromMap(doc.data))
            .toList();
      });
    } on AppwriteException catch (e) {
      debugPrint('Error fetching categories: ${e.message}');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ في جلب التصنيفات: ${e.message}')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _addProduct() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      await AppwriteService.databases.createDocument(
        databaseId: 'mahllnadb',
        collectionId: 'products',
        documentId: ID.unique(),
        data: {
          'name': _nameController.text,
          'description': _descriptionController.text,
          'price': double.parse(_priceController.text),
          'imageUrl': _imageUrlController.text,
          'storeId': widget.merchantStoreId,
          'isAvailable': true, // المنتج الجديد يكون متاحاً بشكل افتراضي
          'categoryId': _selectedCategoryId,
        },
        permissions: [
          Permission.read(Role.any()),
          Permission.write(
            Role.any(),
          ), // تم التعديل هنا للسماح لأي شخص بالكتابة
        ],
      );

      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('تم إضافة المنتج بنجاح!')));
        Navigator.pop(context); // العودة إلى الشاشة الرئيسية للتاجر
      }
    } on AppwriteException catch (e) {
      debugPrint('Error adding product: ${e.message}');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ في إضافة المنتج: ${e.message}')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('إضافة منتج جديد'), centerTitle: true),
      body:
          _isLoading &&
              _categories
                  .isEmpty // فقط أظهر مؤشر التحميل إذا كانت الفئات لا تزال قيد التحميل
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextFormField(
                      controller: _nameController,
                      decoration: const InputDecoration(
                        labelText: 'اسم المنتج',
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'الرجاء إدخال اسم المنتج';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 20),
                    TextFormField(
                      controller: _descriptionController,
                      decoration: const InputDecoration(
                        labelText: 'وصف المنتج',
                      ),
                      maxLines: 3,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'الرجاء إدخال وصف المنتج';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 20),
                    TextFormField(
                      controller: _priceController,
                      decoration: const InputDecoration(
                        labelText: 'السعر (دينار عراقي)',
                      ),
                      keyboardType: TextInputType.number,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'الرجاء إدخال السعر';
                        }
                        if (double.tryParse(value) == null) {
                          return 'الرجاء إدخال رقم صحيح للسعر';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 20),
                    TextFormField(
                      controller: _imageUrlController,
                      decoration: const InputDecoration(
                        labelText: 'رابط صورة المنتج',
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'الرجاء إدخال رابط الصورة';
                        }
                        // يمكن إضافة تحقق إضافي لكونه رابط صالح
                        return null;
                      },
                    ),
                    const SizedBox(height: 20),
                    DropdownButtonFormField<String>(
                      value: _selectedCategoryId,
                      hint: const Text('اختر التصنيف'),
                      decoration: const InputDecoration(
                        labelText: 'التصنيف',
                        border: OutlineInputBorder(),
                      ),
                      items: _categories.map((category) {
                        return DropdownMenuItem(
                          value: category.id,
                          child: Text(category.name),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setState(() {
                          _selectedCategoryId = value;
                        });
                      },
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'الرجاء اختيار تصنيف';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 30),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _isLoading ? null : _addProduct,
                        icon: _isLoading
                            ? const CircularProgressIndicator(
                                color: Colors.white,
                              )
                            : const Icon(Icons.add),
                        label: Text(
                          _isLoading ? 'جاري الإضافة...' : 'إضافة المنتج',
                        ),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          textStyle: const TextStyle(fontSize: 18),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

// --------------------------------------------------------------------------
// 8. صفحة قائمة تعديل المنتجات (EditProductListScreen)
// --------------------------------------------------------------------------
class EditProductListScreen extends StatefulWidget {
  final String merchantStoreId;

  const EditProductListScreen({super.key, required this.merchantStoreId});

  @override
  State<EditProductListScreen> createState() => _EditProductListScreenState();
}

class _EditProductListScreenState extends State<EditProductListScreen> {
  List<Product> _products = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _fetchProducts();
  }

  Future<void> _fetchProducts() async {
    setState(() {
      _isLoading = true;
      _products = [];
    });
    try {
      final appwrite_models.DocumentList response = await AppwriteService
          .databases
          .listDocuments(
            databaseId: 'mahllnadb',
            collectionId: 'products',
            queries: [
              Query.equal('storeId', widget.merchantStoreId),
              Query.orderAsc('name'),
            ],
          );
      setState(() {
        _products = response.documents
            .map((doc) => Product.fromMap(doc.data))
            .toList();
      });
    } on AppwriteException catch (e) {
      debugPrint('Error fetching products for edit: ${e.message}');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ في جلب المنتجات: ${e.message}')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _deleteProduct(String productId) async {
    // تأكيد الحذف
    final bool? confirmDelete = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('تأكيد الحذف'),
          content: const Text('هل أنت متأكد أنك تريد حذف هذا المنتج؟'),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              child: const Text('حذف'),
            ),
          ],
        );
      },
    );

    if (confirmDelete == true) {
      setState(() {
        _isLoading = true;
      });
      try {
        await AppwriteService.databases.deleteDocument(
          databaseId: 'mahllnadb',
          collectionId: 'products',
          documentId: productId,
        );
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('تم حذف المنتج بنجاح!')));
        }
        _fetchProducts(); // إعادة جلب المنتجات بعد الحذف
      } on AppwriteException catch (e) {
        debugPrint('Error deleting product: ${e.message}');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('خطأ في حذف المنتج: ${e.message}')),
          );
        }
      } finally {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('تعديل المنتجات'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _fetchProducts,
            tooltip: 'تحديث المنتجات',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _products.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.inventory_2_outlined,
                    size: 100,
                    color: Colors.grey.shade400,
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'لا توجد منتجات لعرضها. ابدأ بإضافة منتجات جديدة!',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 20, color: Colors.grey.shade700),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => AddProductScreen(
                            merchantStoreId: widget.merchantStoreId,
                          ),
                        ),
                      ).then(
                        (_) => _fetchProducts(),
                      ); // تحديث القائمة بعد العودة
                    },
                    icon: const Icon(Icons.add),
                    label: const Text('إضافة منتج جديد'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 25,
                        vertical: 12,
                      ),
                    ),
                  ),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16.0),
              itemCount: _products.length,
              itemBuilder: (context, index) {
                final product = _products[index];
                return Card(
                  margin: const EdgeInsets.symmetric(vertical: 10.0),
                  elevation: 8.0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18.0),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18.0),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => EditProductScreen(
                            product: product,
                            merchantStoreId: widget.merchantStoreId,
                          ),
                        ),
                      ).then(
                        (_) => _fetchProducts(),
                      ); // تحديث القائمة بعد العودة
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(18.0),
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12.0),
                            child: Image.network(
                              product.imageUrl,
                              width: 90,
                              height: 90,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) =>
                                  Container(
                                    width: 90,
                                    height: 90,
                                    color: Colors.grey[200],
                                    child: Icon(
                                      Icons.broken_image,
                                      size: 45,
                                      color: Colors.grey.shade400,
                                    ),
                                  ),
                            ),
                          ),
                          const SizedBox(width: 18),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  product.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 19,
                                    color: Colors.blueGrey,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  '${product.price.round().toString()} دينار عراقي',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    color: Colors.deepOrange,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: product.isAvailable
                                        ? Colors.green.shade400
                                        : Colors.red.shade400,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    product.isAvailable
                                        ? 'متوفر'
                                        : 'نفد المخزون',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: Icon(
                              Icons.delete,
                              color: Colors.red.shade700,
                              size: 30,
                            ),
                            onPressed: () => _deleteProduct(product.id),
                          ),
                          Icon(
                            Icons.arrow_forward_ios,
                            color: Colors.grey.shade400,
                            size: 22,
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}

// --------------------------------------------------------------------------
// 9. صفحة تعديل منتج فردي (EditProductScreen)
// --------------------------------------------------------------------------
class EditProductScreen extends StatefulWidget {
  final Product product;
  final String merchantStoreId;

  const EditProductScreen({
    super.key,
    required this.product,
    required this.merchantStoreId,
  });

  @override
  State<EditProductScreen> createState() => _EditProductScreenState();
}

class _EditProductScreenState extends State<EditProductScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _descriptionController;
  late TextEditingController _priceController;
  late TextEditingController _imageUrlController;
  late bool _isAvailable;
  String? _selectedCategoryId;
  List<Category> _categories = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.product.name);
    _descriptionController = TextEditingController(
      text: widget.product.description,
    );
    _priceController = TextEditingController(
      text: widget.product.price.toString(),
    );
    _imageUrlController = TextEditingController(text: widget.product.imageUrl);
    _isAvailable = widget.product.isAvailable;
    _selectedCategoryId = widget.product.categoryId;
    _fetchCategories();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _imageUrlController.dispose();
    super.dispose();
  }

  Future<void> _fetchCategories() async {
    setState(() {
      _isLoading = true;
    });
    try {
      final appwrite_models.DocumentList response = await AppwriteService
          .databases
          .listDocuments(databaseId: 'mahllnadb', collectionId: 'categories');
      setState(() {
        _categories = response.documents
            .map((doc) => Category.fromMap(doc.data))
            .toList();
      });
    } on AppwriteException catch (e) {
      debugPrint('Error fetching categories: ${e.message}');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ في جلب التصنيفات: ${e.message}')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _updateProduct() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      await AppwriteService.databases.updateDocument(
        databaseId: 'mahllnadb',
        collectionId: 'products',
        documentId: widget.product.id,
        data: {
          'name': _nameController.text,
          'description': _descriptionController.text,
          'price': double.parse(_priceController.text),
          'imageUrl': _imageUrlController.text,
          'isAvailable': _isAvailable,
          'categoryId': _selectedCategoryId,
        },
        permissions: [
          Permission.read(Role.any()),
          Permission.update(
            Role.any(),
          ), // تم التعديل هنا للسماح لأي شخص بالتحديث
        ],
      );

      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('تم تحديث المنتج بنجاح!')));
        Navigator.pop(context); // العودة إلى قائمة المنتجات
      }
    } on AppwriteException catch (e) {
      debugPrint('Error updating product: ${e.message}');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ في تحديث المنتج: ${e.message}')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('تعديل المنتج'), centerTitle: true),
      body: _isLoading && _categories.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextFormField(
                      controller: _nameController,
                      decoration: const InputDecoration(
                        labelText: 'اسم المنتج',
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'الرجاء إدخال اسم المنتج';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 20),
                    TextFormField(
                      controller: _descriptionController,
                      decoration: const InputDecoration(
                        labelText: 'وصف المنتج',
                      ),
                      maxLines: 3,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'الرجاء إدخال وصف المنتج';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 20),
                    TextFormField(
                      controller: _priceController,
                      decoration: const InputDecoration(
                        labelText: 'السعر (دينار عراقي)',
                      ),
                      keyboardType: TextInputType.number,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'الرجاء إدخال السعر';
                        }
                        if (double.tryParse(value) == null) {
                          return 'الرجاء إدخال رقم صحيح للسعر';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 20),
                    TextFormField(
                      controller: _imageUrlController,
                      decoration: const InputDecoration(
                        labelText: 'رابط صورة المنتج',
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'الرجاء إدخال رابط الصورة';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 20),
                    DropdownButtonFormField<String>(
                      value: _selectedCategoryId,
                      hint: const Text('اختر التصنيف'),
                      decoration: const InputDecoration(
                        labelText: 'التصنيف',
                        border: OutlineInputBorder(),
                      ),
                      items: _categories.map((category) {
                        return DropdownMenuItem(
                          value: category.id,
                          child: Text(category.name),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setState(() {
                          _selectedCategoryId = value;
                        });
                      },
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'الرجاء اختيار تصنيف';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Text(
                          'متوفر في المخزون:',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const Spacer(),
                        Switch(
                          value: _isAvailable,
                          onChanged: (newValue) {
                            setState(() {
                              _isAvailable = newValue;
                            });
                          },
                          activeColor: Colors.green.shade700,
                          inactiveTrackColor: Colors.red.shade200,
                          inactiveThumbColor: Colors.red.shade700,
                        ),
                      ],
                    ),
                    const SizedBox(height: 30),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _isLoading ? null : _updateProduct,
                        icon: _isLoading
                            ? const CircularProgressIndicator(
                                color: Colors.white,
                              )
                            : const Icon(Icons.save),
                        label: Text(
                          _isLoading ? 'جاري التحديث...' : 'حفظ التغييرات',
                        ),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          textStyle: const TextStyle(fontSize: 18),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

// --------------------------------------------------------------------------
// 10. صفحة طلبات التاجر (MerchantOrdersScreen)
// --------------------------------------------------------------------------
class MerchantOrdersScreen extends StatefulWidget {
  final String merchantStoreId;

  const MerchantOrdersScreen({super.key, required this.merchantStoreId});

  @override
  State<MerchantOrdersScreen> createState() => _MerchantOrdersScreenState();
}

class _MerchantOrdersScreenState extends State<MerchantOrdersScreen> {
  List<Order> _merchantOrders = [];
  bool _isLoadingOrders = false;

  final Map<String, Color> _statusColors = {
    'تم ارسال الطلب': Colors.orange.shade600,
    'تم استلام الطلب من قبل المندوب': Colors.blue.shade600,
    'المندوب يقوم بتجهيز الطلب': Colors.purple.shade600,
    'المندوب في طريقه اليك': Colors.green.shade600,
    'تم تسليم الطلب': Colors.teal.shade600,
    'ملغى': Colors.red.shade600,
    'مرفوض': Colors.red.shade600,
  };

  @override
  void initState() {
    super.initState();
    _fetchMerchantOrders();
  }

  Future<void> _fetchMerchantOrders() async {
    setState(() {
      _isLoadingOrders = true;
      _merchantOrders = [];
    });

    try {
      final appwrite_models.DocumentList response = await AppwriteService
          .databases
          .listDocuments(
            databaseId: 'mahllnadb',
            collectionId: 'orders',
            queries: [
              Query.equal('storeId', widget.merchantStoreId),
              Query.orderDesc('orderDate'),
            ],
          );

      _merchantOrders = response.documents
          .map((doc) => Order.fromMap(doc.data))
          .toList();

      for (var order in _merchantOrders) {
        final appwrite_models.DocumentList itemsResponse = await AppwriteService
            .databases
            .listDocuments(
              databaseId: 'mahllnadb',
              collectionId: '688805620036f4c27486', // OrderItems collection ID
              queries: [Query.equal('orderId', order.id)],
            );
        order.items = itemsResponse.documents
            .map((doc) => OrderItem.fromMap(doc.data))
            .toList();
      }
    } on AppwriteException catch (e) {
      debugPrint('Error fetching merchant orders: ${e.message}');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'خطأ في جلب الطلبات: ${e.message}',
              style: const TextStyle(color: Colors.white),
            ),
          ),
        );
      }
      _merchantOrders = [];
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingOrders = false;
        });
      }
    }
  }

  Future<void> _updateOrderStatus(Order order, String newStatus) async {
    setState(() {
      _isLoadingOrders = true; // Show loading while updating
    });
    try {
      await AppwriteService.databases.updateDocument(
        databaseId: 'mahllnadb',
        collectionId: 'orders',
        documentId: order.id,
        data: {'status': newStatus},
        permissions: [
          Permission.read(Role.any()),
          Permission.update(
            Role.any(),
          ), // تم التعديل هنا للسماح لأي شخص بالتحديث
        ],
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تم تحديث حالة الطلب إلى: $newStatus')),
        );
      }
      _fetchMerchantOrders(); // Refresh orders after update
    } on AppwriteException catch (e) {
      debugPrint('Error updating order status: ${e.message}');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ في تحديث حالة الطلب: ${e.message}')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingOrders = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('طلبات المتجر'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _fetchMerchantOrders,
            tooltip: 'تحديث الطلبات',
          ),
        ],
      ),
      body: _isLoadingOrders
          ? const Center(
              child: CircularProgressIndicator(color: Colors.deepPurple),
            )
          : _merchantOrders.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.assignment,
                    size: 100,
                    color: Colors.grey.shade400,
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'لا توجد طلبات لهذا المتجر حاليًا.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 20, color: Colors.grey.shade700),
                  ),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16.0),
              itemCount: _merchantOrders.length,
              itemBuilder: (context, index) {
                final order = _merchantOrders[index];
                return Card(
                  margin: const EdgeInsets.symmetric(vertical: 10.0),
                  elevation: 8.0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18.0),
                  ),
                  child: ExpansionTile(
                    tilePadding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 15,
                    ),
                    title: Text(
                      'معرف الطلب: ${order.id.substring(0, 8)}...',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 19,
                        color: Colors.deepPurple,
                      ),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 8),
                        Text(
                          'التاريخ: ${order.orderDate.toLocal().toString().split(' ')[0]}',
                          style: TextStyle(
                            fontSize: 15,
                            color: Colors.grey.shade600,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          'الإجمالي: ${order.totalAmount.round().toString()} دينار عراقي',
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: Colors.orange,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          'الحالة: ${order.status}',
                          style: TextStyle(
                            color:
                                _statusColors[order.status] ??
                                Colors.grey.shade700,
                            fontWeight: FontWeight.bold,
                            fontSize: 17,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          'الزبون: ${order.customerName}',
                          style: TextStyle(
                            fontSize: 15,
                            color: Colors.grey.shade600,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          'الهاتف: ${order.customerPhone}',
                          style: TextStyle(
                            fontSize: 15,
                            color: Colors.grey.shade600,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          'الموقع: ${order.customerLocation}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 15,
                            color: Colors.grey.shade600,
                          ),
                        ),
                        if (order.notes != null && order.notes!.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 5.0),
                            child: Text(
                              'ملاحظات: ${order.notes}',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 15,
                                fontStyle: FontStyle.italic,
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ),
                      ],
                    ),
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 25.0,
                          vertical: 15.0,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'عناصر الطلب:',
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.blueGrey.shade800,
                                  ),
                            ),
                            const SizedBox(height: 15),
                            if (order.items.isEmpty)
                              Text(
                                'لا توجد عناصر لهذا الطلب.',
                                style: TextStyle(color: Colors.grey.shade600),
                              )
                            else
                              ...order.items.map(
                                (item) => Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 8.0,
                                  ),
                                  child: Row(
                                    children: [
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(
                                          10.0,
                                        ),
                                        child: Image.network(
                                          item.imageUrl,
                                          width: 60,
                                          height: 60,
                                          fit: BoxFit.cover,
                                          errorBuilder:
                                              (context, error, stackTrace) =>
                                                  Container(
                                                    width: 60,
                                                    height: 60,
                                                    color: Colors.grey[200],
                                                    child: Icon(
                                                      Icons.broken_image,
                                                      size: 40,
                                                      color:
                                                          Colors.grey.shade400,
                                                    ),
                                                  ),
                                        ),
                                      ),
                                      const SizedBox(width: 15),
                                      Expanded(
                                        child: Text(
                                          '${item.productName} (x${item.quantity}) - ${item.priceAtOrder.round().toString()} دينار عراقي لكل قطعة',
                                          style: TextStyle(
                                            fontSize: 16,
                                            color: Colors.grey.shade800,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          children: [
                            DropdownButtonFormField<String>(
                              value: order.status,
                              decoration: const InputDecoration(
                                labelText: 'تغيير حالة الطلب',
                                border: OutlineInputBorder(),
                              ),
                              items: _statusColors.keys.map((String status) {
                                return DropdownMenuItem(
                                  value: status,
                                  child: Text(status),
                                );
                              }).toList(),
                              onChanged: (String? newStatus) {
                                if (newStatus != null &&
                                    newStatus != order.status) {
                                  _updateOrderStatus(order, newStatus);
                                }
                              },
                            ),
                            const SizedBox(height: 15),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceAround,
                              children: [
                                ElevatedButton.icon(
                                  onPressed: () {
                                    final String googleMapsUrl =
                                        'https://www.google.com/maps/search/?api=1&query=${order.customerLocation}';
                                    final Uri url = Uri.parse(googleMapsUrl);
                                    launchUrl(
                                      url,
                                      mode: LaunchMode.externalApplication,
                                    );
                                  },
                                  icon: const Icon(Icons.map),
                                  label: const Text('عرض الموقع'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.blue.shade700,
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                ),
                                ElevatedButton.icon(
                                  onPressed: () {
                                    final Uri phoneLaunchUri = Uri(
                                      scheme: 'tel',
                                      path: order.customerPhone,
                                    );
                                    launchUrl(phoneLaunchUri);
                                  },
                                  icon: const Icon(Icons.phone),
                                  label: const Text('اتصال بالزبون'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.green.shade700,
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}

// --------------------------------------------------------------------------
// 11. صفحة تعديل المتجر (MerchantStoreDetailsScreen)
// --------------------------------------------------------------------------
class MerchantStoreDetailsScreen extends StatefulWidget {
  final String merchantStoreId;

  const MerchantStoreDetailsScreen({super.key, required this.merchantStoreId});

  @override
  State<MerchantStoreDetailsScreen> createState() =>
      _MerchantStoreDetailsScreenState();
}

class _MerchantStoreDetailsScreenState
    extends State<MerchantStoreDetailsScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _descriptionController;
  late TextEditingController _imageUrlController;
  Position? _currentStoreLocation;
  String _locationDisplayName = 'جاري تحديد الموقع...';
  Store? _initialStoreData; // لتخزين البيانات الأولية للمتجر
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _fetchStoreDetails();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _imageUrlController.dispose();
    super.dispose();
  }

  Future<void> _fetchStoreDetails() async {
    setState(() {
      _isLoading = true;
    });
    try {
      final appwrite_models.Document storeDoc = await AppwriteService.databases
          .getDocument(
            databaseId: 'mahllnadb',
            collectionId: 'Stores',
            documentId: widget.merchantStoreId,
          );
      _initialStoreData = Store.fromMap(storeDoc.data);
      _nameController = TextEditingController(text: _initialStoreData!.name);
      _descriptionController = TextEditingController(
        text: _initialStoreData!.description,
      );
      _imageUrlController = TextEditingController(
        text: _initialStoreData!.imageUrl,
      );
      _currentStoreLocation = Position(
        latitude: _initialStoreData!.latitude,
        longitude: _initialStoreData!.longitude,
        timestamp: DateTime.now(),
        accuracy: 0.0,
        altitude: 0.0,
        altitudeAccuracy: 0.0, // تم إضافة هذا
        heading: 0.0,
        headingAccuracy: 0.0, // تم إضافة هذا
        speed: 0.0,
        speedAccuracy: 0.0,
      );
      await _updateLocationDisplayName();
    } on AppwriteException catch (e) {
      debugPrint('Error fetching store details: ${e.message}');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ في جلب تفاصيل المتجر: ${e.message}')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _updateLocationDisplayName() async {
    if (_currentStoreLocation != null) {
      try {
        List<geo.Placemark> placemarks = await geo.placemarkFromCoordinates(
          _currentStoreLocation!.latitude,
          _currentStoreLocation!.longitude,
          localeIdentifier: 'ar',
        );
        if (placemarks.isNotEmpty) {
          geo.Placemark place = placemarks.first;
          setState(() {
            _locationDisplayName =
                '${place.locality ?? ''}${place.subLocality != null && place.subLocality!.isNotEmpty ? ', ${place.subLocality}' : ''}, ${place.street ?? ''}'
                    .trim();
            if (_locationDisplayName.isEmpty) {
              _locationDisplayName = place.name ?? 'موقع غير معروف';
            }
          });
        } else {
          setState(() {
            _locationDisplayName = 'الموقع غير معروف';
          });
        }
      } catch (e) {
        debugPrint('Error during reverse geocoding: $e');
        setState(() {
          _locationDisplayName = 'خطأ في تحديد الموقع';
        });
      }
    } else {
      setState(() {
        _locationDisplayName = 'الموقع غير متوفر. يرجى تحديثه.';
      });
    }
  }

  Future<void> _refreshLocation() async {
    setState(() {
      _isLoading = true;
      _locationDisplayName = 'جاري تحديث الموقع...';
    });

    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'خدمات الموقع معطلة. يرجى تفعيلها من إعدادات جهازك.',
          ),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
      setState(() {
        _isLoading = false;
      });
      return;
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text(
              'تم رفض إذن الوصول إلى الموقع. لا يمكن تحديث الموقع.',
            ),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
        setState(() {
          _isLoading = false;
        });
        return;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'تم رفض إذن الوصول إلى الموقع بشكل دائم. يرجى تفعيله من إعدادات الجهاز.',
          ),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
      setState(() {
        _isLoading = false;
      });
      return;
    }

    try {
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      setState(() {
        _currentStoreLocation = position;
      });
      await _updateLocationDisplayName();
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('تم تحديث الموقع بنجاح!')));
    } catch (e) {
      debugPrint('Error getting location for store: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('خطأ في تحديث الموقع: $e')));
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _openMap() async {
    if (_currentStoreLocation == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'لا يوجد موقع متاح لفتحه على الخريطة. يرجى تحديث الموقع أولاً.',
          ),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
      return;
    }

    final String googleMapsUrl =
        'https://www.google.com/maps/search/?api=1&query=${_currentStoreLocation!.latitude},${_currentStoreLocation!.longitude}';
    final Uri url = Uri.parse(googleMapsUrl);

    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } else {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('تعذر فتح الخريطة. الرابط: $googleMapsUrl'),
          backgroundColor: Theme.of(context).colorScheme.error,
          duration: const Duration(seconds: 5),
        ),
      );
      debugPrint('Could not launch $url');
    }
  }

  Future<void> _updateStoreDetails() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    if (_currentStoreLocation == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('الرجاء تحديد موقع المتجر أولاً.')),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      await AppwriteService.databases.updateDocument(
        databaseId: 'mahllnadb',
        collectionId: 'Stores',
        documentId: widget.merchantStoreId,
        data: {
          'name': _nameController.text,
          'description': _descriptionController.text,
          'imageUrl': _imageUrlController.text,
          'latitude': _currentStoreLocation!.latitude,
          'longitude': _currentStoreLocation!.longitude,
        },
        permissions: [
          Permission.read(Role.any()),
          Permission.update(
            Role.any(),
          ), // تم التعديل هنا للسماح لأي شخص بالتحديث
        ],
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم تحديث تفاصيل المتجر بنجاح!')),
        );
        Navigator.pop(context); // العودة إلى الشاشة الرئيسية للتاجر
      }
    } on AppwriteException catch (e) {
      debugPrint('Error updating store details: ${e.message}');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ في تحديث تفاصيل المتجر: ${e.message}')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_initialStoreData == null && _isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('تعديل المتجر')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (_initialStoreData == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('تعديل المتجر')),
        body: Center(
          child: Text('تعذر جلب تفاصيل المتجر. تأكد من صحة معرف المتجر.'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('تعديل المتجر'), centerTitle: true),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: 'اسم المتجر'),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'الرجاء إدخال اسم المتجر';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: _descriptionController,
                decoration: const InputDecoration(labelText: 'وصف المتجر'),
                maxLines: 3,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'الرجاء إدخال وصف المتجر';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: _imageUrlController,
                decoration: const InputDecoration(
                  labelText: 'رابط صورة المتجر',
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'الرجاء إدخال رابط الصورة';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),
              Text(
                'موقع المتجر:',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Icon(
                    Icons.location_on,
                    color: Theme.of(context).primaryColor,
                    size: 26,
                  ),
                  const SizedBox(width: 15),
                  Expanded(
                    child: Text(
                      _locationDisplayName,
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey.shade700,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 15),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _isLoading
                          ? null
                          : _refreshLocation, // تمكين الزر عند عدم التحميل
                      icon: _isLoading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : const Icon(Icons.my_location, size: 20),
                      label: Text(
                        _isLoading ? 'جاري التحديث...' : 'تحديث الموقع',
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue.shade600,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 12,
                        ),
                        textStyle: const TextStyle(fontSize: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 5,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _isLoading
                          ? null
                          : _openMap, // تمكين الزر عند عدم التحميل
                      icon: const Icon(Icons.map, size: 20),
                      label: const Text('عرض على الخريطة'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.orange.shade600,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 12,
                        ),
                        textStyle: const TextStyle(fontSize: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 5,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 30),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _isLoading
                      ? null
                      : _updateStoreDetails, // تمكين الزر عند عدم التحميل
                  icon: _isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Icon(Icons.save),
                  label: Text(_isLoading ? 'جاري الحفظ...' : 'حفظ التغييرات'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    textStyle: const TextStyle(fontSize: 18),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// --------------------------------------------------------------------------
// 12. صفحة الإحصائيات والدفعات (AnalyticsScreen)
// --------------------------------------------------------------------------
class AnalyticsScreen extends StatefulWidget {
  final String merchantStoreId;

  const AnalyticsScreen({super.key, required this.merchantStoreId});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  List<Order> _allOrders = [];
  bool _isLoading = false;
  double _totalRevenue = 0.0;
  double _ourCommission = 0.0;
  double _outstandingPayments = 0.0; // الدفعات المستحقة لنا من التاجر

  // تم نقل هذا التعريف إلى هنا
  final Map<String, Color> _statusColors = {
    'تم ارسال الطلب': Colors.orange.shade600,
    'تم استلام الطلب من قبل المندوب': Colors.blue.shade600,
    'المندوب يقوم بتجهيز الطلب': Colors.purple.shade600,
    'المندوب في طريقه اليك': Colors.green.shade600,
    'تم تسليم الطلب': Colors.teal.shade600,
    'ملغى': Colors.red.shade600,
    'مرفوض': Colors.red.shade600,
  };

  @override
  void initState() {
    super.initState();
    _fetchAnalyticsData();
  }

  Future<void> _fetchAnalyticsData() async {
    setState(() {
      _isLoading = true;
      _allOrders = [];
      _totalRevenue = 0.0;
      _ourCommission = 0.0;
      // لا يتم تصفير _outstandingPayments هنا، لأنه يمثل الدفعات التراكمية
    });

    try {
      final appwrite_models.DocumentList response = await AppwriteService
          .databases
          .listDocuments(
            databaseId: 'mahllnadb',
            collectionId: 'orders',
            queries: [
              Query.equal('storeId', widget.merchantStoreId),
              Query.orderDesc('orderDate'),
            ],
          );

      _allOrders = response.documents
          .map((doc) => Order.fromMap(doc.data))
          .toList();

      double currentTotalRevenue = 0.0;
      double currentOurCommission = 0.0;

      for (var order in _allOrders) {
        // فقط احسب الإيرادات والعمولة من الطلبات التي تم تسليمها
        if (order.status == 'تم تسليم الطلب') {
          currentTotalRevenue += order.totalAmount;
          currentOurCommission += order.totalAmount * 0.05; // 5% عمولة
        }
      }

      setState(() {
        _totalRevenue = currentTotalRevenue;
        _ourCommission = currentOurCommission;
        // هنا، يجب أن يتم تحميل _outstandingPayments من مكان ثابت في قاعدة البيانات
        // أو يتم حسابه بشكل تراكمي بطريقة أكثر تعقيداً.
        // لغرض العرض، سنفترض أنه يزيد مع كل عمولة غير مدفوعة.
        // في تطبيق حقيقي، سيكون هناك حقل في Appwrite لتتبع هذا.
        // مثال بسيط: إذا لم يكن هناك نظام دفع، فإن العمولة المستحقة هي كل العمولة المحسوبة.
        _outstandingPayments =
            currentOurCommission; // هذا تبسيط، يجب أن يكون من حقل قاعدة بيانات
      });
    } on AppwriteException catch (e) {
      debugPrint('Error fetching analytics data: ${e.message}');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ في جلب بيانات الإحصائيات: ${e.message}')),
        );
      }
      _allOrders = [];
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _clearOutstandingPayments() async {
    // هذه الدالة ستقوم بتصفير الدفعات المستحقة في الواجهة فقط.
    // في تطبيق حقيقي، يجب أن تقوم بتحديث حقل في قاعدة البيانات (مثلاً في وثيقة المتجر)
    // لتسجيل أن التاجر قد سدد هذه الدفعات.
    final bool? confirmClear = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('تأكيد تصفير الدفعات'),
          content: const Text(
            'هل أنت متأكد أن التاجر قد سدد الدفعات المستحقة وتريد تصفيرها؟',
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
              child: const Text('تأكيد'),
            ),
          ],
        );
      },
    );

    if (confirmClear == true) {
      // هنا يجب أن يتم تحديث حقل في Appwrite (مثلاً حقل 'outstandingCommission' في وثيقة المتجر)
      // لغرض هذا المثال، سنقوم بتصفيره في الواجهة فقط.
      setState(() {
        _outstandingPayments = 0.0;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم تصفير الدفعات المستحقة بنجاح!')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('الإحصائيات والدفعات'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _fetchAnalyticsData,
            tooltip: 'تحديث البيانات',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Card(
                    elevation: 8,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'ملخص الإيرادات:',
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 15),
                          _buildAnalyticsRow(
                            'إجمالي الإيرادات من الطلبات المسلمة:',
                            '${_totalRevenue.round().toString()} دينار عراقي',
                            Colors.green.shade700,
                          ),
                          const SizedBox(height: 10),
                          _buildAnalyticsRow(
                            'عمولتنا (5%):',
                            '${_ourCommission.round().toString()} دينار عراقي',
                            Colors.blue.shade700,
                          ),
                          const Divider(height: 30, thickness: 1.5),
                          _buildAnalyticsRow(
                            'الدفعات المستحقة علينا للتاجر:',
                            '${(_totalRevenue - _ourCommission).round().toString()} دينار عراقي',
                            Colors.purple.shade700,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 30),
                  Card(
                    elevation: 8,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                    color: Colors.red.shade50, // لون مميز للدفعات المستحقة
                    child: Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'الدفعات المستحقة لنا من التاجر:',
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.red.shade800,
                                ),
                          ),
                          const SizedBox(height: 15),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'المبلغ المستحق:',
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(color: Colors.red.shade700),
                              ),
                              Text(
                                '${_outstandingPayments.round().toString()} دينار عراقي',
                                style: TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.red.shade900,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: _outstandingPayments > 0
                                  ? _clearOutstandingPayments
                                  : null,
                              icon: const Icon(Icons.check_circle),
                              label: const Text(
                                'تصفير الدفعات المستحقة (تم السداد)',
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.green.shade600,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 15,
                                ),
                                textStyle: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 30),
                  Text(
                    'سجل الطلبات (للحساب):',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 15),
                  _allOrders.isEmpty
                      ? Center(
                          child: Text(
                            'لا توجد طلبات لعرضها في الإحصائيات.',
                            style: TextStyle(color: Colors.grey.shade700),
                          ),
                        )
                      : ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: _allOrders.length,
                          itemBuilder: (context, index) {
                            final order = _allOrders[index];
                            return Card(
                              margin: const EdgeInsets.symmetric(vertical: 8.0),
                              elevation: 4.0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12.0),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(16.0),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'الطلب #${order.id.substring(0, 8)}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 17,
                                      ),
                                    ),
                                    const SizedBox(height: 5),
                                    Text(
                                      'التاريخ: ${order.orderDate.toLocal().toString().split(' ')[0]}',
                                    ),
                                    Text(
                                      'الحالة: ${order.status}',
                                      style: TextStyle(
                                        color: _statusColors[order.status],
                                      ),
                                    ),
                                    Text(
                                      'المجموع: ${order.totalAmount.round().toString()} دينار عراقي',
                                    ),
                                    if (order.status == 'تم تسليم الطلب')
                                      Text(
                                        'عمولة التطبيق: ${(order.totalAmount * 0.05).round().toString()} دينار عراقي',
                                        style: const TextStyle(
                                          color: Colors.blue,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ],
              ),
            ),
    );
  }

  Widget _buildAnalyticsRow(String label, String value, Color color) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: Theme.of(context).textTheme.titleMedium),
        Text(
          value,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }
}
