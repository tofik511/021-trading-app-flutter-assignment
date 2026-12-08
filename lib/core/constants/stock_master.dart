import '../../models/stock/stock.dart';
import '../utils/money.dart';

/// The only place stock reference data is defined.
///
/// Prices are illustrative simulation values in paise, in steps of 5 paise.
/// They are not real market quotes.
abstract final class StockMaster {
  static const List<Stock> all = [
    Stock(
      symbol: 'RELIANCE',
      companyName: 'Reliance Industries',
      initialPrice: Money.fromPaise(142550),
      previousClose: Money.fromPaise(141830),
    ),
    Stock(
      symbol: 'TCS',
      companyName: 'Tata Consultancy Services',
      initialPrice: Money.fromPaise(312000),
      previousClose: Money.fromPaise(314275),
    ),
    Stock(
      symbol: 'INFY',
      companyName: 'Infosys',
      initialPrice: Money.fromPaise(154875),
      previousClose: Money.fromPaise(153640),
    ),
    Stock(
      symbol: 'HDFCBANK',
      companyName: 'HDFC Bank',
      initialPrice: Money.fromPaise(98460),
      previousClose: Money.fromPaise(97915),
    ),
    Stock(
      symbol: 'ICICIBANK',
      companyName: 'ICICI Bank',
      initialPrice: Money.fromPaise(138720),
      previousClose: Money.fromPaise(139505),
    ),
    Stock(
      symbol: 'SBIN',
      companyName: 'State Bank of India',
      initialPrice: Money.fromPaise(95230),
      previousClose: Money.fromPaise(94685),
    ),
    Stock(
      symbol: 'ITC',
      companyName: 'ITC',
      initialPrice: Money.fromPaise(40585),
      previousClose: Money.fromPaise(40810),
    ),
    Stock(
      symbol: 'LT',
      companyName: 'Larsen & Toubro',
      initialPrice: Money.fromPaise(392400),
      previousClose: Money.fromPaise(389950),
    ),
    Stock(
      symbol: 'BHARTIARTL',
      companyName: 'Bharti Airtel',
      initialPrice: Money.fromPaise(209680),
      previousClose: Money.fromPaise(208345),
    ),
    Stock(
      symbol: 'AXISBANK',
      companyName: 'Axis Bank',
      initialPrice: Money.fromPaise(124365),
      previousClose: Money.fromPaise(125020),
    ),
  ];

  static final Map<String, Stock> _bySymbol = {
    for (final stock in all) stock.symbol: stock,
  };

  /// Returns null for an unknown symbol, e.g. one read from corrupted storage.
  static Stock? find(String symbol) => _bySymbol[symbol];
}
