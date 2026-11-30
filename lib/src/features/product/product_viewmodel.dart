import 'package:flutter/material.dart';
import 'package:vendas_app/src/data/repositories/product/product_repository.dart';
import 'package:vendas_app/src/models/product_model.dart';

/// Opções de ordenação do catálogo de produtos.
enum ProductSortOption {
  nameAsc('Nome (A–Z)', Icons.sort_by_alpha),
  nameDesc('Nome (Z–A)', Icons.sort_by_alpha),
  priceAsc('Menor preço', Icons.arrow_upward),
  priceDesc('Maior preço', Icons.arrow_downward);

  const ProductSortOption(this.label, this.icon);

  final String label;
  final IconData icon;
}

class ProductViewModel extends ChangeNotifier {
  final ProductRepository _repository;

  List<ProductModel> _allProducts = [];
  List<ProductModel> _filteredProducts = [];

  bool _isLoading = false;
  String _currentCategory = 'Todos';

  /// Ordenação escolhida pelo usuário. `null` mantém a ordem de cadastro.
  ProductSortOption? _sortOption;

  ProductViewModel(this._repository);

  List<ProductModel> get products => _filteredProducts;
  bool get isLoading => _isLoading;
  String get currentCategory => _currentCategory;
  ProductSortOption? get sortOption => _sortOption;

  List<String> get categories {
    final cats = _allProducts.map((p) => p.category).toSet().toList();
    cats.insert(0, 'Todos');
    return cats;
  }

  Future<void> loadProducts() async {
    _isLoading = true;
    notifyListeners();

    _allProducts = await _repository.getAll();
    _applyFilters();

    _isLoading = false;
    notifyListeners();
  }

  Future<void> addProduct(ProductModel product) async {
    await _repository.add(product);
    await loadProducts();
  }

  Future<void> toggleFavorite(String productId) async {
    final index = _allProducts.indexWhere((p) => p.id == productId);
    if (index != -1) {
      final product = _allProducts[index];
      final updatedProduct = product.copyWith(isFavorite: !product.isFavorite);
      await _repository.update(updatedProduct);
      await loadProducts();
    }
  }

  void filterByCategory(String category) {
    _currentCategory = category;
    _applyFilters();
    notifyListeners();
  }

  /// Ordena o catálogo. A escolha é mantida ao filtrar, favoritar ou
  /// cadastrar produtos.
  void sortBy(ProductSortOption option) {
    _sortOption = option;
    _applySort();
    notifyListeners();
  }

  void sortByName({bool ascending = true}) {
    sortBy(ascending ? ProductSortOption.nameAsc : ProductSortOption.nameDesc);
  }

  void sortByPrice({bool ascending = true}) {
    sortBy(
      ascending ? ProductSortOption.priceAsc : ProductSortOption.priceDesc,
    );
  }

  void _applyFilters() {
    if (_currentCategory == 'Todos') {
      _filteredProducts = List.from(_allProducts);
    } else {
      _filteredProducts = _allProducts.where((p) => p.category == _currentCategory).toList();
    }
    _applySort();
  }

  void _applySort() {
    int byName(ProductModel a, ProductModel b) => a.name.toLowerCase().compareTo(b.name.toLowerCase());
    int byPrice(ProductModel a, ProductModel b) => a.price.compareTo(b.price);

    switch (_sortOption) {
      case null:
        return;
      case ProductSortOption.nameAsc:
        _filteredProducts.sort(byName);
      case ProductSortOption.nameDesc:
        _filteredProducts.sort((a, b) => byName(b, a));
      case ProductSortOption.priceAsc:
        _filteredProducts.sort(byPrice);
      case ProductSortOption.priceDesc:
        _filteredProducts.sort((a, b) => byPrice(b, a));
    }
  }
}
