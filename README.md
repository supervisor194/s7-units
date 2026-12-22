# s7-units

Dimensional unit algebra, parsing, conversion, and formatting package (`S7Units`) shared across `Engage-DTO`, `Engage-Parser`, `Engage-Authoring`, `Engage-Backend`, and `Engage.app`.

## Core Components
- **`ExpressionUnit` & `DimensionalSignature`:** Exact dimensional analysis (`mass`, `length`, `time`, `temperature`, `scaleToSI`, `offsetToSI`), algebraic `*` / `/` cancellation (including dimensionless ratios like `%` and `kg/lbs`), and string expression parsing (`ExpressionUnit.resolve(_:keep:)`).
- **`StandardUnits`:** Built-in physical, culinary, rate, energy, pressure (`mmHg`, `Pa`, `psi`), concentration (`mg/dL`, `dL`), and ratio (`%`) units organized by `UnitCategory`.
- **`ConversionEngine`:** Safe cross-unit conversions (including offset temperature conversions) that reject incompatible dimensions.
- **`persistentKey` & Cached Registry:** Deterministic 16-character lowercase hex SHA-256 keys (`ExpressionUnit.persistentKey`) for cross-device storage (`AnswerData`, SwiftData) backed by an in-memory, lock-protected cache for `all`, `userUnits`, `fetch(key:)`, and `resolve(_:keep:)`.
- **`LocaleNumberFormatter`:** Locale-aware numeric formatting helpers.

## Testing
```bash
swift test --package-path s7-units
```
*(48 / 48 Swift Testing tests passing across 3 suites.)*
