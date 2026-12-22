import Testing
@testable import S7Units

@Suite("Unit Engine Physics & Conversion Tests")
struct UnitEngineTests {
    
    // Base units for testing
    let meters = StandardUnits.meters
    let seconds = StandardUnits.seconds
    let kilograms = StandardUnits.kilograms
    
    // MARK: - 1. Signature & Math Tests
    
    @Test("test unitless")
    func testUnitless() {
        let finalUnits = StandardUnits.none * StandardUnits.none
        
        #expect(finalUnits.symbol == "")
        #expect(finalUnits.signature.length == 0)
    }
    
    @Test("Unit Multiplication creates correct dimensional signatures")
    func testUnitMultiplication() {
        let area = StandardUnits.meters * StandardUnits.meters
        
        #expect(area.symbol == "m²")
        #expect(area.signature.length == 2)
        #expect(area.signature.mass == 0)
        #expect(area.category == .area) // Compound unit fallback
    }
    
    @Test("Unit Division cancels out identical units")
    func testUnitDivisionCancellation() {
        let canceled = StandardUnits.meters / StandardUnits.meters
        
        #expect(canceled == StandardUnits.none)
        #expect(canceled.signature.isDimensionless == true)
    }
    
    @Test("Hardcoded compound units match dynamic mathematical creation")
    func testCompoundUnitEquivalence() {
        // Dynamically creating miles per hour
        let dynamicMPH = StandardUnits.miles / StandardUnits.hours
        
        // Comparing to the one we defined in StandardUnits
        #expect(dynamicMPH.signature.isEquivalent(to: StandardUnits.milesPerHour.signature))
        #expect(dynamicMPH.signature.length == 1)
        #expect(dynamicMPH.signature.time == -1)
    }
    
    // MARK: - 2. Basic Conversions
    
    @Test("Convert Length: Miles to Kilometers")
    func testMilesToKilometers() throws {
        let result = ConversionEngine.convert(
            value: 5.0,
            from: StandardUnits.miles,
            to: StandardUnits.kilometers
        )
        
        let unwrapped = try #require(result)
        // 5 miles * 1.60934 = 8.04672 km
        #expect(abs(unwrapped - 8.04672) < 0.0001)
    }
    
    @Test("Convert Mass: Pounds to Kilograms")
    func testPoundsToKilograms() throws {
        let result = ConversionEngine.convert(
            value: 150.0,
            from: StandardUnits.pounds,
            to: StandardUnits.kilograms
        )
        
        let unwrapped = try #require(result)
        // 150 lbs * 0.453592 = 68.0388 kg
        #expect(abs(unwrapped - 68.0388) < 0.001)
    }
    
    // MARK: - 3. Temperature Conversions (Offset Logic)
    
    @Test("Convert Temperature: Celsius to Fahrenheit")
    func testCelsiusToFahrenheit() throws {
        let result = ConversionEngine.convert(
            value: 100.0, // Boiling point of water
            from: StandardUnits.celsius,
            to: StandardUnits.fahrenheit
        )
        
        let unwrapped = try #require(result)
        #expect(abs(unwrapped - 212.0) < 0.001)
    }
    
    @Test("Convert Temperature: Fahrenheit to Celsius")
    func testFahrenheitToCelsius() throws {
        let result = ConversionEngine.convert(
            value: 32.0, // Freezing point of water
            from: StandardUnits.fahrenheit,
            to: StandardUnits.celsius
        )
        
        let unwrapped = try #require(result)
        #expect(abs(unwrapped - 0.0) < 0.001)
    }
    
    // MARK: - 4. Dynamic Compound Conversions (The "Magic" Feature)
    
    @Test("Convert dynamically created speeds (mi/min -> km/h)")
    func testDynamicSpeedConversion() throws {
        // User inputs distance in miles and time in minutes
        let milesPerMinute = StandardUnits.miles / StandardUnits.minutes
        
        // We want to display it as km/h
        let result = ConversionEngine.convert(
            value: 1.0, // 1 mile per minute (60 mph)
            from: milesPerMinute,
            to: StandardUnits.kilometersPerHour
        )
        
        let unwrapped = try #require(result)
        
        // 60 mph in km/h is ~96.5606
        #expect(abs(unwrapped - 96.5606) < 0.001)
    }
    
    // MARK: - 5. Failure States
    
    @Test("Conversion fails when dimensions do not match")
    func testDimensionalMismatchFails() {
        // Trying to convert Mass to Length should return nil
        let result = ConversionEngine.convert(
            value: 10.0,
            from: StandardUnits.pounds,
            to: StandardUnits.meters
        )
        
        #expect(result == nil)
    }
    
    @Test("Conversion fails when converting Volume to Area")
    func testVolumeToAreaFails() {
        let area = StandardUnits.meters * StandardUnits.meters
        
        let result = ConversionEngine.convert(
            value: 10.0,
            from: StandardUnits.gallons, // length^3
            to: area                     // length^2
        )
        
        #expect(result == nil)
    }
    
    // MARK: - Volume Conversions
    
    @Test("Convert Culinary Ratios: Tablespoons to Teaspoons")
    func testTablespoonsToTeaspoons() throws {
        let result = ConversionEngine.convert(
            value: 2.0,
            from: StandardUnits.tablespoons,
            to: StandardUnits.teaspoons
        )
        
        let unwrapped = try #require(result)
        // 1 tbsp = 3 tsp -> 2 tbsp = 6 tsp
        #expect(abs(unwrapped - 6.0) < 0.0001)
    }
    
    @Test("Convert US Customary Cup to Fluid Ounces & Tablespoons")
    func testUSCupConversions() throws {
        let flOzResult = ConversionEngine.convert(
            value: 1.0,
            from: StandardUnits.cups,
            to: StandardUnits.fluidOunces
        )
        let tbspResult = ConversionEngine.convert(
            value: 1.0,
            from: StandardUnits.cups,
            to: StandardUnits.tablespoons
        )
        
        let flOz = try #require(flOzResult)
        let tbsp = try #require(tbspResult)
        
        #expect(abs(flOz - 8.0) < 0.001)   // 1 US Cup = 8 fl oz
        #expect(abs(tbsp - 16.0) < 0.001)  // 1 US Cup = 16 tbsp
    }
    
    @Test("Distinguish US Customary Cup vs Metric Cup")
    func testMetricVsCustomaryCup() throws {
        let metricCupInMl = ConversionEngine.convert(
            value: 1.0,
            from: StandardUnits.metricCups,
            to: StandardUnits.milliliters
        )
        let customaryCupInMl = ConversionEngine.convert(
            value: 1.0,
            from: StandardUnits.cups,
            to: StandardUnits.milliliters
        )
        
        let metricMl = try #require(metricCupInMl)
        let customaryMl = try #require(customaryCupInMl)
        
        #expect(abs(metricMl - 250.0) < 0.001)      // Metric Cup = exactly 250 ml
        #expect(abs(customaryMl - 236.588) < 0.01)  // US Customary Cup ≈ 236.588 ml
    }
    
    @Test("Convert Liquid Volume: Gallons to Quarts and Pints")
    func testGallonSubdivisions() throws {
        let quarts = try #require(ConversionEngine.convert(
            value: 1.0,
            from: StandardUnits.gallons,
            to: StandardUnits.quarts
        ))
        let pints = try #require(ConversionEngine.convert(
            value: 1.0,
            from: StandardUnits.gallons,
            to: StandardUnits.pints
        ))
        
        #expect(abs(quarts - 4.0) < 0.001) // 1 gallon = 4 quarts
        #expect(abs(pints - 8.0) < 0.001)  // 1 gallon = 8 pints
    }
    
    @Test("Algebraic cancellation removes terms completely")
    func testUnitCancellation() throws {
        // (meters * seconds) / seconds
        let compound = (meters * seconds) / seconds
        
        // The seconds should algebraically cancel out (1 - 1 = 0)
        #expect(compound == meters)
        
        // The canonical symbol shouldn't have any residual "sec" tokens
        #expect(compound.symbol == "m")
        #expect(compound.terms["sec"] == nil)
    }
    
    @Test("Multiple paths to Acceleration produce identical canonical units")
    func testAccelerationMultiplePaths() throws {
        // Path 1: (m / s) / s
        let velocity = meters / seconds
        let accel1 = velocity / seconds
        
        // Path 2: m / (s * s)
        let accel2 = meters / (seconds * seconds)
        
        // 1. Check strict equivalence
        #expect(accel1 == accel2)
        #expect(accel1.signature == accel2.signature)
        
        // 2. Check canonical symbol generation
        // Both should algebraically resolve to ["m": 1, "sec": -2]
        // The generator sorts alphabetically and formats as "m/sec²"
        #expect(accel1.symbol == "m/s²")
        #expect(accel2.symbol == "m/s²")
    }
    
    @Test("Explicit aliased units equate mathematically to raw derived units")
    func testExplicitAliasEquivalence() throws {
        // Create an explicit alias for Force
        let explicitNewtons = ExpressionUnit(symbol: "N", wrapping: kilograms * meters / (seconds * seconds))
        
        // Compute raw force: kg * m / sec²
        let rawForceUnit = kilograms * (meters / (seconds * seconds))
        
        // 1. They must evaluate as equal (signatures match)
        #expect(rawForceUnit.isEquivalent(to: explicitNewtons))
        
        // 2. But their symbols behave appropriately!
        #expect(explicitNewtons.symbol == "N")
        
        // The raw unit sorts terms alphabetically: kg(1), m(1), sec(-2) -> "kg·m/sec²"
        #expect(rawForceUnit.symbol == "kg·m/s²")
    }
    
    @Test("Derived Acceleration and Force Unit Derivations")
    func testForceAndAccelerationDerivations() throws {
        let mass = StandardUnits.kilograms
        let distance = StandardUnits.meters
        let time = StandardUnits.seconds
        
        // Velocity: m / sec
        let velocity = distance / time
        #expect(velocity.category == .speed)
        
        // Acceleration: (m / sec) / sec -> m/sec²
        let acceleration = velocity / time
        #expect(acceleration == StandardUnits.metersPerSecondSquared)
        #expect(acceleration.category == .acceleration)
        
        // Force: kg * (m/sec²) -> kg·m/sec² (which is equivalent to Newtons)
        let force = mass * acceleration
        #expect(force.isEquivalent(to: StandardUnits.newtons))
        #expect(force.category == .force)
    }
    
    
    @Test("Derived Units are consistent regardless of mathematical grouping")
    func testAccelerationUnitComputations() throws {
        let meters = StandardUnits.meters
        let seconds = StandardUnits.seconds
        
        // Path 1: (m / sec) / sec
        let velocity = meters / seconds
        let a1 = velocity / seconds
        
        // Path 2: m / (sec * sec)
        let a2 = meters / (seconds * seconds)
        
        // The underlying units attached must match mathematically
        #expect(a1 == a2)
        
        // The canonical symbols should identical and perfectly reduced
        #expect(a1.symbol == "m/s²")
        #expect(a2.symbol == "m/s²")
        
        // Both should land squarely in the acceleration category
        #expect(a1.category == .acceleration)
        #expect(a2.category == .acceleration)
    }
    
    // MARK: - 6. Dimensionless Conversion Ratios & Algebraic Cancellation
    
    @Test("Dimensionless conversion ratio (kg / lbs) is not unitless and cancels properly")
    func testDimensionlessConversionRatio() {
        let kgPerLb = StandardUnits.kilograms / StandardUnits.pounds
        
        #expect(kgPerLb.signature.isDimensionless)
        #expect(!kgPerLb.isUnitless)
        #expect(kgPerLb.symbol == "kg/lbs")
        #expect(kgPerLb.terms == ["kg": 1, "lbs": -1])
        
        // lbs * (kg / lbs) -> kg
        let lbsTimesRatio = StandardUnits.pounds * kgPerLb
        #expect(lbsTimesRatio.symbol == "kg")
        #expect(lbsTimesRatio.terms == ["kg": 1])
        #expect(lbsTimesRatio.isEquivalent(to: StandardUnits.kilograms))
        #expect(lbsTimesRatio.category == .mass)
        
        // Commutative order: (kg / lbs) * lbs -> kg
        let ratioTimesLbs = kgPerLb * StandardUnits.pounds
        #expect(ratioTimesLbs.symbol == "kg")
        #expect(ratioTimesLbs.terms == ["kg": 1])
        #expect(ratioTimesLbs.isEquivalent(to: StandardUnits.kilograms))
        
        // Reciprocal cancellation: (kg / lbs) * (lbs / kg) -> StandardUnits.none
        let lbPerKg = StandardUnits.pounds / StandardUnits.kilograms
        let cancelled = kgPerLb * lbPerKg
        #expect(cancelled == StandardUnits.none)
        #expect(cancelled.isUnitless)
        
        // Division by ratio: kg / (kg / lbs) -> lbs
        let divided = StandardUnits.kilograms / kgPerLb
        #expect(divided.symbol == "lbs")
        #expect(divided.terms == ["lbs": 1])
        #expect(divided.isEquivalent(to: StandardUnits.pounds))
        
        // Division by unitless scalar preserves numerator unit
        let dividedByNone = StandardUnits.pounds / StandardUnits.none
        #expect(dividedByNone == StandardUnits.pounds)
        #expect(dividedByNone.symbol == "lbs")
    }
    
    @Test("Chained VO2 and CCF metabolic unit cancellation produces kg, ml/min, and kcal/min")
    func testMetabolicUnitCancellationChain() {
        let lbs = StandardUnits.pounds
        let kgPerLb = StandardUnits.kilograms / StandardUnits.pounds
        let vo2Unit = StandardUnits.milliliters / (StandardUnits.kilograms * StandardUnits.minutes)
        let ccfUnit = StandardUnits.milliliters / StandardUnits.kilocalories
        
        let value0Unit = lbs * kgPerLb
        #expect(value0Unit.symbol == "kg")
        #expect(value0Unit.isEquivalent(to: StandardUnits.kilograms))
        
        let value1Unit = value0Unit * vo2Unit
        #expect(value1Unit.symbol == "ml/min")
        #expect(value1Unit.category == .flowRate)
        #expect(value1Unit.isEquivalent(to: StandardUnits.milliliters / StandardUnits.minutes))
        
        let value2Unit = value1Unit / ccfUnit
        #expect(value2Unit.symbol == "kcal/min")
        #expect(value2Unit.category == .power)
        #expect(value2Unit.isEquivalent(to: StandardUnits.kilocalories / StandardUnits.minutes))
    }
    
    @Test("Floating-point round-trip cancellations remain equivalent across non-decimal SI scales")
    func testFloatingPointRoundTripEquivalence() {
        let pairs: [(ExpressionUnit, ExpressionUnit)] = [
            (StandardUnits.pounds, StandardUnits.kilograms),
            (StandardUnits.ounces, StandardUnits.kilograms),
            (StandardUnits.feet, StandardUnits.meters),
            (StandardUnits.inches, StandardUnits.centimeters),
            (StandardUnits.gallons, StandardUnits.milliliters),
            (StandardUnits.cups, StandardUnits.milliliters),
        ]
        
        for (source, target) in pairs {
            let ratio = target / source
            #expect(!ratio.isUnitless)
            let cancelled = source * ratio
            #expect(cancelled.symbol == target.symbol)
            #expect(cancelled.isEquivalent(to: target))
            #expect((cancelled / target) == StandardUnits.none)
        }
    }

    // MARK: - 7. Vitals Units (mmHg, %, mg/dL, dL) Algebra & Categories

    @Test("Vitals units have accurate categories, compatibility, and algebraic behavior")
    func testVitalsUnitsAlgebraAndCategories() throws {
        // Categories & compatibility
        #expect(StandardUnits.millimetersOfMercury.category == .pressure)
        #expect(StandardUnits.millimetersOfMercury.isCompatible(with: StandardUnits.pascals))
        #expect(StandardUnits.millimetersOfMercury.isCompatible(with: StandardUnits.poundsPerSquareInch))

        #expect(StandardUnits.deciliters.category == .volume)
        #expect(StandardUnits.deciliters.isCompatible(with: StandardUnits.milliliters))
        #expect(StandardUnits.deciliters.isCompatible(with: StandardUnits.liters))

        #expect(StandardUnits.milligramsPerDeciliter.category == .density)
        #expect(StandardUnits.milligramsPerDeciliter.canonicalSymbol == "mg/dL")
        #expect(StandardUnits.milligramsPerDeciliter.isCompatible(with: StandardUnits.grams / StandardUnits.liters))
        #expect(StandardUnits.milligramsPerDeciliter.isCompatible(with: StandardUnits.kilograms / (StandardUnits.meters * StandardUnits.meters * StandardUnits.meters)))

        #expect(StandardUnits.percent.category == .ratio)
        #expect(StandardUnits.percent.signature.isDimensionless)
        #expect(!StandardUnits.percent.isUnitless)
        #expect(StandardUnits.none.category == .none)

        // Algebraic cancellation: (mg/dL) * dL -> mg
        let massFromConc = StandardUnits.milligramsPerDeciliter * StandardUnits.deciliters
        #expect(massFromConc.symbol == "mg")
        #expect(massFromConc.category == .mass)
        #expect(massFromConc.isEquivalent(to: StandardUnits.milligrams))

        // Concentration * liters -> mass (100 mg/dL * 1 l = 1 g)
        let concTimesLiter = StandardUnits.milligramsPerDeciliter * StandardUnits.liters
        #expect(concTimesLiter.category == .mass)
        let grams = try #require(ConversionEngine.convert(value: 100.0, from: concTimesLiter, to: StandardUnits.grams))
        #expect(abs(grams - 1.0) < 1e-9)

        // Pressure * area -> force (1 mmHg * 1 m² = 133.322387415 N)
        let forceFromMmHg = StandardUnits.millimetersOfMercury * (StandardUnits.meters * StandardUnits.meters)
        #expect(forceFromMmHg.category == .force)
        let newtons = try #require(ConversionEngine.convert(value: 1.0, from: forceFromMmHg, to: StandardUnits.newtons))
        #expect(abs(newtons - 133.322387415) < 1e-6)

        // Percentage algebra
        #expect((StandardUnits.percent / StandardUnits.percent) == StandardUnits.none)
        #expect((StandardUnits.percent * StandardUnits.none) == StandardUnits.percent)
        #expect((StandardUnits.percent / StandardUnits.none) == StandardUnits.percent)

        let percentPerMin = StandardUnits.percent / StandardUnits.minutes
        #expect(percentPerMin.symbol == "%/min")
        #expect(percentPerMin.category == .rate)

        let percentOfMeter = StandardUnits.percent * StandardUnits.meters
        #expect(percentOfMeter.category == .length)
        #expect(percentOfMeter.isEquivalent(to: StandardUnits.centimeters))
    }

    @Test("All core units have unique persistentKeys and round-trip via fetch")
    func testCorePersistentKeysUniqueAndFetchable() {
        var seenKeys = Set<String>()
        for unit in StandardUnits.core {
            let key = unit.persistentKey
            #expect(key.count == 16)
            #expect(key.allSatisfy { ($0 >= "0" && $0 <= "9") || ($0 >= "a" && $0 <= "f") })
            #expect(seenKeys.insert(key).inserted, "Duplicate persistentKey for unit \(unit.symbol)")
            #expect(ExpressionUnit.fetch(key: key) == unit)
        }
    }
    
}
