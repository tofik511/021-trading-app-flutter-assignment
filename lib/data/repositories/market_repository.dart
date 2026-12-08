import '../../models/market/stock_price.dart';
import '../services/mock_market_data_service.dart';

/// Read-only access to market data. Features depend on this, not on how prices
/// are generated.
class MarketRepository {
  const MarketRepository(this._service);

  final MockMarketDataService _service;

  StockPrice latest(String symbol) => _service.latest(symbol);

  /// Every tick, for market-wide summaries. Rows should use [watch].
  Stream<StockPrice> get ticks => _service.ticks;

  Stream<StockPrice> watch(String symbol) =>
      _service.ticks.where((price) => price.symbol == symbol);
}
