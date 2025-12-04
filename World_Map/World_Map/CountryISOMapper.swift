//
//  CountryISOMapper.swift
//  HoppyCenter
//
//  Comprehensive country name → ISO 3166-1 alpha-2 code mapping
//

import Foundation

struct CountryISOMapper {
    
    // MARK: - Public API
    
    /// Convert country name to ISO code
    static func isoCode(from countryName: String) -> String {
        let normalized = countryName.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        
        // Try exact match first
        if let code = countryMapping[normalized] {
            return code
        }
        
        // Try partial matches (for cases like "United States" vs "United States of America")
        for (key, value) in countryMapping {
            if normalized.contains(key) || key.contains(normalized) {
                return value
            }
        }
        
        print("⚠️ No ISO mapping for '\(countryName)'")
        return countryName.isEmpty ? "UNKNOWN" : countryName.uppercased().prefix(2).description
    }
    
    /// Get country name from ISO code
    static func countryName(from isoCode: String) -> String {
        let code = isoCode.uppercased()
        
        for (name, iso) in countryMapping {
            if iso == code {
                return name.capitalized
            }
        }
        
        return isoCode
    }
    
    /// Convert country name to flag emoji
    static func flag(from countryName: String) -> String {
        let isoCode = isoCode(from: countryName)
        return flagEmoji(from: isoCode)
    }
    
    /// Convert ISO 3166-1 alpha-2 code to flag emoji
    static func flagEmoji(from isoCode: String) -> String {
        let code = isoCode.uppercased()
        guard code.count == 2 else { return "🌍" }
        
        // Each letter becomes a regional indicator symbol
        // Unicode regional indicator A = U+1F1E6 (127462)
        // 'A' ASCII = 65, so offset = 127462 - 65 = 127397
        let base: UInt32 = 127397
        var emoji = ""
        
        for scalar in code.unicodeScalars {
            if let regionalIndicator = Unicode.Scalar(base + scalar.value) {
                emoji.append(String(regionalIndicator))
            }
        }
        
        return emoji.isEmpty ? "🌍" : emoji
    }
    
    /// Get short display name for a country (useful for widgets)
    static func shortName(from countryName: String) -> String {
        let normalized = countryName.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        
        if let short = shortNameMapping[normalized] {
            return short
        }
        
        // Truncate if still too long
        if countryName.count > 12 {
            return String(countryName.prefix(11)) + "…"
        }
        
        return countryName
    }
    
    // MARK: - Continent API
    
    /// Get continent for a country name
    static func continent(from countryName: String) -> String {
        let normalized = countryName.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        
        // Try exact match first
        if let continent = continentMapping[normalized] {
            return continent
        }
        
        // Try partial matches
        for (key, value) in continentMapping {
            if normalized.contains(key) || key.contains(normalized) {
                return value
            }
        }
        
        print("⚠️ No continent mapping for '\(countryName)'")
        return "Unknown"
    }
    
    /// Get all countries in a continent
    static func countries(in continent: String) -> [String] {
        let normalizedContinent = continent.lowercased()
        
        return continentMapping
            .filter { $0.value.lowercased() == normalizedContinent }
            .map { $0.key.capitalized }
    }
    
    /// Get all continents
    static func allContinents() -> [String] {
        return ["Africa", "Asia", "Europe", "North America", "South America", "Oceania"]
    }
    
    /// Get set of continents explored from a list of countries
    static func continentsExplored(from countries: [String]) -> Set<String> {
        var continents: Set<String> = []
        for country in countries {
            let cont = continent(from: country)
            if cont != "Unknown" {
                continents.insert(cont)
            }
        }
        return continents
    }
    
    /// Count of unique countries per continent from a list
    static func countriesPerContinent(from countries: [String]) -> [String: Int] {
        var result: [String: Set<String>] = [:]
        
        for country in countries {
            let cont = continent(from: country)
            if cont != "Unknown" {
                result[cont, default: []].insert(country.lowercased())
            }
        }
        
        return result.mapValues { $0.count }
    }
    
    // MARK: - Short Name Mapping
    
    private static let shortNameMapping: [String: String] = [
        "united states": "USA",
        "united states of america": "USA",
        "united kingdom": "UK",
        "great britain": "UK",
        "czech republic": "Czechia",
        "south korea": "S. Korea",
        "north korea": "N. Korea",
        "new zealand": "NZ",
        "south africa": "S. Africa",
        "dominican republic": "Dom. Rep.",
        "trinidad and tobago": "Trinidad",
        "bosnia and herzegovina": "Bosnia",
        "united arab emirates": "UAE",
        "central african republic": "CAR",
        "democratic republic of the congo": "DRC",
        "papua new guinea": "PNG",
        "saint kitts and nevis": "St. Kitts",
        "saint vincent and the grenadines": "St. Vincent",
        "sao tome and principe": "São Tomé",
        "antigua and barbuda": "Antigua"
    ]
    
    // MARK: - Continent Mapping (All 195 countries)
    
    private static let continentMapping: [String: String] = [
        // AFRICA (54 countries)
        "algeria": "Africa",
        "angola": "Africa",
        "benin": "Africa",
        "botswana": "Africa",
        "burkina faso": "Africa",
        "burundi": "Africa",
        "cabo verde": "Africa",
        "cape verde": "Africa",
        "cameroon": "Africa",
        "central african republic": "Africa",
        "chad": "Africa",
        "comoros": "Africa",
        "congo": "Africa",
        "democratic republic of the congo": "Africa",
        "drc": "Africa",
        "dr congo": "Africa",
        "congo-kinshasa": "Africa",
        "côte d'ivoire": "Africa",
        "ivory coast": "Africa",
        "djibouti": "Africa",
        "egypt": "Africa",
        "equatorial guinea": "Africa",
        "eritrea": "Africa",
        "eswatini": "Africa",
        "swaziland": "Africa",
        "ethiopia": "Africa",
        "gabon": "Africa",
        "gambia": "Africa",
        "ghana": "Africa",
        "guinea": "Africa",
        "guinea-bissau": "Africa",
        "kenya": "Africa",
        "lesotho": "Africa",
        "liberia": "Africa",
        "libya": "Africa",
        "madagascar": "Africa",
        "malawi": "Africa",
        "mali": "Africa",
        "mauritania": "Africa",
        "mauritius": "Africa",
        "morocco": "Africa",
        "mozambique": "Africa",
        "namibia": "Africa",
        "niger": "Africa",
        "nigeria": "Africa",
        "rwanda": "Africa",
        "sao tome and principe": "Africa",
        "senegal": "Africa",
        "seychelles": "Africa",
        "sierra leone": "Africa",
        "somalia": "Africa",
        "south africa": "Africa",
        "south sudan": "Africa",
        "sudan": "Africa",
        "tanzania": "Africa",
        "togo": "Africa",
        "tunisia": "Africa",
        "uganda": "Africa",
        "zambia": "Africa",
        "zimbabwe": "Africa",
        
        // ASIA (49 countries)
        "afghanistan": "Asia",
        "armenia": "Asia",
        "azerbaijan": "Asia",
        "bahrain": "Asia",
        "bangladesh": "Asia",
        "bhutan": "Asia",
        "brunei": "Asia",
        "cambodia": "Asia",
        "china": "Asia",
        "cyprus": "Asia",
        "georgia": "Asia",
        "india": "Asia",
        "indonesia": "Asia",
        "iran": "Asia",
        "iraq": "Asia",
        "israel": "Asia",
        "japan": "Asia",
        "jordan": "Asia",
        "kazakhstan": "Asia",
        "kuwait": "Asia",
        "kyrgyzstan": "Asia",
        "laos": "Asia",
        "lebanon": "Asia",
        "malaysia": "Asia",
        "maldives": "Asia",
        "mongolia": "Asia",
        "myanmar": "Asia",
        "burma": "Asia",
        "nepal": "Asia",
        "north korea": "Asia",
        "korea, north": "Asia",
        "oman": "Asia",
        "pakistan": "Asia",
        "palestine": "Asia",
        "philippines": "Asia",
        "qatar": "Asia",
        "russia": "Asia",
        "russian federation": "Asia",
        "saudi arabia": "Asia",
        "singapore": "Asia",
        "south korea": "Asia",
        "korea, south": "Asia",
        "korea": "Asia",
        "sri lanka": "Asia",
        "syria": "Asia",
        "taiwan": "Asia",
        "tajikistan": "Asia",
        "thailand": "Asia",
        "timor-leste": "Asia",
        "east timor": "Asia",
        "turkey": "Asia",
        "türkiye": "Asia",
        "turkmenistan": "Asia",
        "united arab emirates": "Asia",
        "uae": "Asia",
        "uzbekistan": "Asia",
        "vietnam": "Asia",
        "viet nam": "Asia",
        "yemen": "Asia",
        "hong kong": "Asia",
        "macau": "Asia",
        
        // EUROPE (44 countries)
        "albania": "Europe",
        "andorra": "Europe",
        "austria": "Europe",
        "belarus": "Europe",
        "belgium": "Europe",
        "belgique": "Europe",
        "belgië": "Europe",
        "bosnia and herzegovina": "Europe",
        "bosnia": "Europe",
        "bulgaria": "Europe",
        "croatia": "Europe",
        "czech republic": "Europe",
        "czechia": "Europe",
        "denmark": "Europe",
        "estonia": "Europe",
        "finland": "Europe",
        "france": "Europe",
        "germany": "Europe",
        "greece": "Europe",
        "hungary": "Europe",
        "iceland": "Europe",
        "ireland": "Europe",
        "italy": "Europe",
        "kosovo": "Europe",
        "latvia": "Europe",
        "liechtenstein": "Europe",
        "lithuania": "Europe",
        "luxembourg": "Europe",
        "malta": "Europe",
        "moldova": "Europe",
        "monaco": "Europe",
        "montenegro": "Europe",
        "netherlands": "Europe",
        "north macedonia": "Europe",
        "macedonia": "Europe",
        "norway": "Europe",
        "poland": "Europe",
        "portugal": "Europe",
        "romania": "Europe",
        "san marino": "Europe",
        "serbia": "Europe",
        "slovakia": "Europe",
        "slovenia": "Europe",
        "spain": "Europe",
        "sweden": "Europe",
        "switzerland": "Europe",
        "ukraine": "Europe",
        "united kingdom": "Europe",
        "uk": "Europe",
        "great britain": "Europe",
        "england": "Europe",
        "scotland": "Europe",
        "wales": "Europe",
        "northern ireland": "Europe",
        "vatican city": "Europe",
        
        // NORTH AMERICA (23 countries)
        "antigua and barbuda": "North America",
        "bahamas": "North America",
        "barbados": "North America",
        "belize": "North America",
        "canada": "North America",
        "costa rica": "North America",
        "cuba": "North America",
        "dominica": "North America",
        "dominican republic": "North America",
        "el salvador": "North America",
        "grenada": "North America",
        "guatemala": "North America",
        "haiti": "North America",
        "honduras": "North America",
        "jamaica": "North America",
        "mexico": "North America",
        "nicaragua": "North America",
        "panama": "North America",
        "saint kitts and nevis": "North America",
        "saint lucia": "North America",
        "saint vincent and the grenadines": "North America",
        "trinidad and tobago": "North America",
        "united states": "North America",
        "united states of america": "North America",
        "usa": "North America",
        "america": "North America",
        "puerto rico": "North America",
        
        // SOUTH AMERICA (12 countries)
        "argentina": "South America",
        "bolivia": "South America",
        "brazil": "South America",
        "chile": "South America",
        "colombia": "South America",
        "ecuador": "South America",
        "guyana": "South America",
        "paraguay": "South America",
        "peru": "South America",
        "suriname": "South America",
        "uruguay": "South America",
        "venezuela": "South America",
        
        // OCEANIA (14 countries)
        "australia": "Oceania",
        "fiji": "Oceania",
        "kiribati": "Oceania",
        "marshall islands": "Oceania",
        "micronesia": "Oceania",
        "nauru": "Oceania",
        "new zealand": "Oceania",
        "palau": "Oceania",
        "papua new guinea": "Oceania",
        "samoa": "Oceania",
        "solomon islands": "Oceania",
        "tonga": "Oceania",
        "tuvalu": "Oceania",
        "vanuatu": "Oceania"
    ]
    
    // MARK: - Complete mapping of 193 UN member countries + territories
    
    private static let countryMapping: [String: String] = [
        // A
        "afghanistan": "AF",
        "albania": "AL",
        "algeria": "DZ",
        "andorra": "AD",
        "angola": "AO",
        "antigua and barbuda": "AG",
        "argentina": "AR",
        "armenia": "AM",
        "australia": "AU",
        "austria": "AT",
        "azerbaijan": "AZ",
        
        // B
        "bahamas": "BS",
        "bahrain": "BH",
        "bangladesh": "BD",
        "barbados": "BB",
        "belarus": "BY",
        "belgium": "BE",
        "belgique": "BE",
        "belgië": "BE",
        "belize": "BZ",
        "benin": "BJ",
        "bhutan": "BT",
        "bolivia": "BO",
        "bosnia and herzegovina": "BA",
        "bosnia": "BA",
        "botswana": "BW",
        "brazil": "BR",
        "brunei": "BN",
        "bulgaria": "BG",
        "burkina faso": "BF",
        "burundi": "BI",
        
        // C
        "cabo verde": "CV",
        "cape verde": "CV",
        "cambodia": "KH",
        "cameroon": "CM",
        "canada": "CA",
        "central african republic": "CF",
        "chad": "TD",
        "chile": "CL",
        "china": "CN",
        "colombia": "CO",
        "comoros": "KM",
        "congo": "CG",
        "costa rica": "CR",
        "croatia": "HR",
        "cuba": "CU",
        "cyprus": "CY",
        "czech republic": "CZ",
        "czechia": "CZ",
        
        // D
        "democratic republic of the congo": "CD",
        "drc": "CD",
        "dr congo": "CD",
        "congo-kinshasa": "CD",
        "denmark": "DK",
        "djibouti": "DJ",
        "dominica": "DM",
        "dominican republic": "DO",
        
        // E
        "east timor": "TL",
        "timor-leste": "TL",
        "ecuador": "EC",
        "egypt": "EG",
        "el salvador": "SV",
        "equatorial guinea": "GQ",
        "eritrea": "ER",
        "estonia": "EE",
        "eswatini": "SZ",
        "swaziland": "SZ",
        "ethiopia": "ET",
        
        // F
        "fiji": "FJ",
        "finland": "FI",
        "france": "FR",
        
        // G
        "gabon": "GA",
        "gambia": "GM",
        "georgia": "GE",
        "germany": "DE",
        "ghana": "GH",
        "greece": "GR",
        "grenada": "GD",
        "guatemala": "GT",
        "guinea": "GN",
        "guinea-bissau": "GW",
        "guyana": "GY",
        
        // H
        "haiti": "HT",
        "honduras": "HN",
        "hong kong": "HK",
        "hungary": "HU",
        
        // I
        "iceland": "IS",
        "india": "IN",
        "indonesia": "ID",
        "iran": "IR",
        "iraq": "IQ",
        "ireland": "IE",
        "israel": "IL",
        "italy": "IT",
        "ivory coast": "CI",
        "côte d'ivoire": "CI",
        
        // J
        "jamaica": "JM",
        "japan": "JP",
        "jordan": "JO",
        
        // K
        "kazakhstan": "KZ",
        "kenya": "KE",
        "kiribati": "KI",
        "korea, north": "KP",
        "north korea": "KP",
        "korea, south": "KR",
        "south korea": "KR",
        "korea": "KR",
        "kosovo": "XK",
        "kuwait": "KW",
        "kyrgyzstan": "KG",
        
        // L
        "laos": "LA",
        "latvia": "LV",
        "lebanon": "LB",
        "lesotho": "LS",
        "liberia": "LR",
        "libya": "LY",
        "liechtenstein": "LI",
        "lithuania": "LT",
        "luxembourg": "LU",
        
        // M
        "macau": "MO",
        "madagascar": "MG",
        "malawi": "MW",
        "malaysia": "MY",
        "maldives": "MV",
        "mali": "ML",
        "malta": "MT",
        "marshall islands": "MH",
        "mauritania": "MR",
        "mauritius": "MU",
        "mexico": "MX",
        "micronesia": "FM",
        "moldova": "MD",
        "monaco": "MC",
        "mongolia": "MN",
        "montenegro": "ME",
        "morocco": "MA",
        "mozambique": "MZ",
        "myanmar": "MM",
        "burma": "MM",
        
        // N
        "namibia": "NA",
        "nauru": "NR",
        "nepal": "NP",
        "netherlands": "NL",
        "new zealand": "NZ",
        "nicaragua": "NI",
        "niger": "NE",
        "nigeria": "NG",
        "north macedonia": "MK",
        "macedonia": "MK",
        "norway": "NO",
        
        // O
        "oman": "OM",
        
        // P
        "pakistan": "PK",
        "palau": "PW",
        "palestine": "PS",
        "panama": "PA",
        "papua new guinea": "PG",
        "paraguay": "PY",
        "peru": "PE",
        "philippines": "PH",
        "poland": "PL",
        "portugal": "PT",
        "puerto rico": "PR",
        
        // Q
        "qatar": "QA",
        
        // R
        "romania": "RO",
        "russia": "RU",
        "russian federation": "RU",
        "rwanda": "RW",
        
        // S
        "saint kitts and nevis": "KN",
        "saint lucia": "LC",
        "saint vincent and the grenadines": "VC",
        "samoa": "WS",
        "san marino": "SM",
        "sao tome and principe": "ST",
        "saudi arabia": "SA",
        "senegal": "SN",
        "serbia": "RS",
        "seychelles": "SC",
        "sierra leone": "SL",
        "singapore": "SG",
        "slovakia": "SK",
        "slovenia": "SI",
        "solomon islands": "SB",
        "somalia": "SO",
        "south africa": "ZA",
        "south sudan": "SS",
        "spain": "ES",
        "sri lanka": "LK",
        "sudan": "SD",
        "suriname": "SR",
        "sweden": "SE",
        "switzerland": "CH",
        "syria": "SY",
        
        // T
        "taiwan": "TW",
        "tajikistan": "TJ",
        "tanzania": "TZ",
        "thailand": "TH",
        "togo": "TG",
        "tonga": "TO",
        "trinidad and tobago": "TT",
        "tunisia": "TN",
        "turkey": "TR",
        "türkiye": "TR",
        "turkmenistan": "TM",
        "tuvalu": "TV",
        
        // U
        "uganda": "UG",
        "ukraine": "UA",
        "united arab emirates": "AE",
        "uae": "AE",
        "united kingdom": "GB",
        "uk": "GB",
        "great britain": "GB",
        "england": "GB",
        "scotland": "GB",
        "wales": "GB",
        "northern ireland": "GB",
        "united states": "US",
        "united states of america": "US",
        "usa": "US",
        "america": "US",
        "uruguay": "UY",
        "uzbekistan": "UZ",
        
        // V
        "vanuatu": "VU",
        "vatican city": "VA",
        "venezuela": "VE",
        "vietnam": "VN",
        "viet nam": "VN",
        
        // Y
        "yemen": "YE",
        
        // Z
        "zambia": "ZM",
        "zimbabwe": "ZW"
    ]
}
