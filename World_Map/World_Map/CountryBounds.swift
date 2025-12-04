// Complete camera positions for all countries
// Add this to your BeerWorldMapScene.swift, replacing the cameraForCountry function

/// Returns a camera focused on a specific country
//
//  CountryBounds.swift
//  HoppyCenter
//
//  Complete bounding boxes for all 193+ countries
//

import Foundation

struct CountryBounds {
    
    /// Returns (latMin, latMax, lonMin, lonMax) for a country ISO code
    static func getBounds(for iso: String) -> (Double, Double, Double, Double)? {
        return allBounds[iso]
    }
    
    private static let allBounds: [String: (Double, Double, Double, Double)] = [
        // Americas (34 countries)
        "AG": (16.9, 17.7, -62.0, -61.7),       // Antigua and Barbuda
        "AR": (-55.1, -21.8, -73.6, -53.6),     // Argentina
        "BB": (13.0, 13.3, -59.7, -59.4),       // Barbados
        "BZ": (15.9, 18.5, -89.2, -87.5),       // Belize
        "BO": (-22.9, -9.7, -69.6, -57.5),      // Bolivia
        "BR": (-35.0, 6.0, -75.0, -34.0),       // Brazil
        "BS": (20.9, 27.3, -79.0, -72.7),       // Bahamas
        "CA": (41.7, 83.1, -141.0, -52.6),      // Canada
        "CL": (-55.9, -17.5, -75.6, -66.4),     // Chile
        "CO": (-4.3, 12.6, -79.1, -66.8),       // Colombia
        "CR": (8.0, 11.3, -86.0, -82.5),        // Costa Rica
        "CU": (19.8, 23.3, -84.9, -74.1),       // Cuba
        "DM": (15.2, 15.6, -61.5, -61.2),       // Dominica
        "DO": (17.5, 19.9, -72.0, -68.3),       // Dominican Republic
        "EC": (-5.0, 1.7, -81.1, -75.2),        // Ecuador
        "SV": (13.1, 14.4, -90.1, -87.7),       // El Salvador
        "GD": (12.0, 12.5, -61.8, -61.4),       // Grenada
        "GT": (13.7, 17.8, -92.2, -88.2),       // Guatemala
        "GY": (1.2, 8.6, -61.4, -56.5),         // Guyana
        "HN": (12.9, 16.0, -89.3, -83.1),       // Honduras
        "HT": (18.0, 20.1, -74.5, -71.6),       // Haiti
        "JM": (17.7, 18.5, -78.4, -76.2),       // Jamaica
        "KN": (17.1, 17.4, -62.9, -62.5),       // Saint Kitts and Nevis
        "LC": (13.7, 14.1, -61.1, -60.9),       // Saint Lucia
        "MX": (14.5, 32.7, -118.5, -86.7),      // Mexico
        "NI": (10.7, 15.0, -87.7, -82.6),       // Nicaragua
        "PA": (7.2, 9.6, -83.0, -77.2),         // Panama
        "PY": (-27.6, -19.3, -62.6, -54.3),     // Paraguay
        "PE": (-18.3, 0.0, -81.3, -68.7),       // Peru
        "SR": (1.8, 6.0, -58.1, -53.9),         // Suriname
        "TT": (10.0, 11.3, -61.9, -60.5),       // Trinidad and Tobago
        "US": (24.0, 71.0, -170.0, -50.0),      // United States
        "UY": (-35.0, -30.1, -58.4, -53.1),     // Uruguay
        "VC": (12.6, 13.4, -61.5, -61.1),       // Saint Vincent and the Grenadines
        "VE": (0.6, 12.2, -73.4, -59.8),        // Venezuela
        
        // Europe (44 countries)
        "AL": (39.6, 42.7, 19.3, 21.1),         // Albania
        "AD": (42.4, 42.7, 1.4, 1.8),           // Andorra
        "AT": (46.4, 49.0, 9.5, 17.2),          // Austria
        "BY": (51.3, 56.2, 23.2, 32.8),         // Belarus
        "BE": (49.4, 51.6, 2.4, 6.5),           // Belgium
        "BA": (42.6, 45.3, 15.7, 19.6),         // Bosnia and Herzegovina
        "BG": (41.2, 44.2, 22.4, 28.6),         // Bulgaria
        "HR": (42.4, 46.5, 13.5, 19.4),         // Croatia
        "CY": (34.6, 35.7, 32.3, 34.6),         // Cyprus
        "CZ": (48.6, 51.1, 12.1, 18.9),         // Czech Republic
        "DK": (54.6, 57.7, 8.1, 15.2),          // Denmark
        "EE": (57.5, 59.7, 21.8, 28.2),         // Estonia
        "FI": (59.8, 70.1, 20.5, 31.6),         // Finland
        "FR": (41.3, 51.1, -5.2, 9.7),          // France
        "DE": (47.3, 55.1, 5.9, 15.0),          // Germany
        "GR": (34.8, 41.8, 19.3, 28.3),         // Greece
        "HU": (45.7, 48.6, 16.1, 22.9),         // Hungary
        "IS": (63.4, 66.5, -24.5, -13.5),       // Iceland
        "IE": (51.4, 55.4, -10.5, -6.0),        // Ireland
        "IT": (36.6, 47.1, 6.6, 18.5),          // Italy
        "XK": (41.9, 43.3, 20.0, 21.8),         // Kosovo
        "LV": (55.7, 58.1, 21.0, 28.2),         // Latvia
        "LI": (47.0, 47.3, 9.5, 9.6),           // Liechtenstein
        "LT": (53.9, 56.5, 21.0, 26.8),         // Lithuania
        "LU": (49.4, 50.2, 5.7, 6.5),           // Luxembourg
        "MK": (40.9, 42.4, 20.5, 23.0),         // North Macedonia
        "MT": (35.8, 36.1, 14.2, 14.6),         // Malta
        "MD": (45.5, 48.5, 26.6, 30.1),         // Moldova
        "MC": (43.7, 43.8, 7.4, 7.4),           // Monaco
        "ME": (41.9, 43.6, 18.5, 20.4),         // Montenegro
        "NL": (50.7, 53.6, 3.3, 7.3),           // Netherlands
        "NO": (57.9, 71.2, 4.5, 31.1),          // Norway
        "PL": (49.0, 54.8, 14.1, 24.1),         // Poland
        "PT": (36.9, 42.2, -9.5, -6.2),         // Portugal
        "RO": (43.6, 48.3, 20.3, 29.7),         // Romania
        "RU": (41.2, 81.9, 19.6, 180.0),        // Russia
        "SM": (43.9, 44.0, 12.4, 12.5),         // San Marino
        "RS": (42.2, 46.2, 18.8, 23.0),         // Serbia
        "SK": (47.7, 49.6, 16.8, 22.6),         // Slovakia
        "SI": (45.4, 46.9, 13.4, 16.6),         // Slovenia
        "ES": (36.0, 43.8, -9.3, 3.3),          // Spain
        "SE": (55.3, 69.1, 11.1, 24.2),         // Sweden
        "CH": (45.8, 47.8, 6.0, 10.5),          // Switzerland
        "UA": (44.4, 52.4, 22.1, 40.2),         // Ukraine
        "GB": (49.9, 60.9, -8.6, 1.8),          // United Kingdom
        "VA": (41.9, 41.9, 12.4, 12.5),         // Vatican City
        
        // Africa (54 countries)
        "DZ": (18.9, 37.1, -8.7, 12.0),         // Algeria
        "AO": (-18.0, -4.4, 11.7, 24.1),        // Angola
        "BJ": (6.2, 12.4, 0.8, 3.9),            // Benin
        "BW": (-26.9, -17.8, 20.0, 29.4),       // Botswana
        "BF": (9.4, 15.1, -5.5, 2.4),           // Burkina Faso
        "BI": (-4.5, -2.3, 29.0, 30.8),         // Burundi
        "CM": (1.7, 13.1, 8.5, 16.2),           // Cameroon
        "CV": (14.8, 17.2, -25.4, -22.7),       // Cabo Verde
        "CF": (2.2, 11.0, 14.4, 27.5),          // Central African Republic
        "TD": (7.4, 23.5, 13.5, 24.0),          // Chad
        "KM": (-12.4, -11.4, 43.2, 44.5),       // Comoros
        "CG": (-5.0, 3.7, 11.2, 18.6),          // Congo
        "CD": (-13.5, 5.5, 12.0, 31.5),         // Democratic Republic of Congo (DRC)
        "CI": (4.4, 10.7, -8.6, -2.5),          // Côte d'Ivoire
        "DJ": (10.9, 12.7, 41.8, 43.4),         // Djibouti
        "EG": (22.0, 31.7, 24.7, 36.9),         // Egypt
        "GQ": (0.9, 2.3, 9.3, 11.3),            // Equatorial Guinea
        "ER": (12.4, 18.0, 36.4, 43.1),         // Eritrea
        "ET": (3.4, 14.9, 33.0, 48.0),          // Ethiopia
        "GA": (-4.0, 2.3, 8.7, 14.5),           // Gabon
        "GM": (13.1, 13.8, -16.8, -13.8),       // Gambia
        "GH": (4.7, 11.2, -3.3, 1.2),           // Ghana
        "GN": (7.2, 12.7, -15.1, -7.6),         // Guinea
        "GW": (11.0, 12.7, -16.7, -13.6),       // Guinea-Bissau
        "KE": (-4.7, 5.0, 33.9, 41.9),          // Kenya
        "LS": (-30.7, -28.6, 27.0, 29.5),       // Lesotho
        "LR": (4.3, 8.6, -11.5, -7.4),          // Liberia
        "LY": (19.5, 33.2, 9.3, 25.2),          // Libya
        "MG": (-25.6, -11.9, 43.2, 50.5),       // Madagascar
        "MW": (-17.1, -9.4, 32.7, 35.9),        // Malawi
        "ML": (10.1, 25.0, -12.2, 4.2),         // Mali
        "MR": (14.7, 27.3, -17.1, -4.8),        // Mauritania
        "MU": (-20.5, -19.9, 57.3, 63.5),       // Mauritius
        "MA": (27.7, 35.9, -13.2, -1.0),        // Morocco
        "MZ": (-26.9, -10.5, 30.2, 40.8),       // Mozambique
        "NA": (-28.9, -16.9, 11.7, 25.3),       // Namibia
        "NE": (11.7, 23.5, 0.2, 16.0),          // Niger
        "NG": (4.3, 13.9, 2.7, 14.7),           // Nigeria
        "RW": (-2.8, -1.1, 28.9, 30.9),         // Rwanda
        "ST": (-0.4, 1.7, 6.5, 7.5),            // São Tomé and Príncipe
        "SN": (12.3, 16.7, -17.5, -11.4),       // Senegal
        "SC": (-10.0, -4.3, 46.2, 56.3),        // Seychelles
        "SL": (6.9, 10.0, -13.3, -10.3),        // Sierra Leone
        "SO": (-1.7, 12.0, 41.0, 51.4),         // Somalia
        "ZA": (-34.8, -22.1, 16.5, 32.9),       // South Africa
        "SS": (3.5, 12.2, 24.1, 35.9),          // South Sudan
        "SD": (8.7, 22.0, 21.8, 38.6),          // Sudan
        "TZ": (-11.7, -1.0, 29.3, 40.4),        // Tanzania
        "TG": (6.1, 11.1, 0.0, 1.8),            // Togo
        "TN": (30.2, 37.3, 7.5, 11.6),          // Tunisia
        "UG": (-1.5, 4.2, 29.6, 35.0),          // Uganda
        "ZM": (-18.1, -8.2, 22.0, 33.7),        // Zambia
        "ZW": (-22.4, -15.6, 25.2, 33.1),       // Zimbabwe
        
        // Asia (48 countries)
        "AF": (29.4, 38.5, 60.5, 75.0),         // Afghanistan
        "AM": (38.8, 41.3, 43.4, 46.6),         // Armenia
        "AZ": (38.4, 41.9, 44.8, 50.4),         // Azerbaijan
        "BH": (25.8, 26.3, 50.5, 50.7),         // Bahrain
        "BD": (20.7, 26.6, 88.0, 92.7),         // Bangladesh
        "BT": (26.7, 28.3, 88.8, 92.1),         // Bhutan
        "BN": (4.0, 5.1, 114.1, 115.4),         // Brunei
        "KH": (10.4, 14.7, 102.3, 107.6),       // Cambodia
        "CN": (18.2, 53.6, 73.5, 135.1),        // China
        "GE": (41.0, 43.6, 40.0, 46.7),         // Georgia
        "IN": (8.1, 35.5, 68.2, 97.4),          // India
        "ID": (-11.0, 6.1, 95.0, 141.0),        // Indonesia
        "IR": (25.1, 39.8, 44.0, 63.3),         // Iran
        "IQ": (29.1, 37.4, 38.8, 48.6),         // Iraq
        "IL": (29.5, 33.3, 34.3, 35.9),         // Israel
        "JP": (20.0, 46.0, 122.0, 153.0),       // Japan
        "JO": (29.2, 33.4, 34.9, 39.3),         // Jordan
        "KZ": (40.6, 55.4, 46.5, 87.3),         // Kazakhstan
        "KW": (28.5, 30.1, 46.6, 48.5),         // Kuwait
        "KG": (39.2, 43.2, 69.3, 80.3),         // Kyrgyzstan
        "LA": (13.9, 22.5, 100.1, 107.7),       // Laos
        "LB": (33.1, 34.7, 35.1, 36.6),         // Lebanon
        "MY": (0.9, 7.4, 99.6, 119.3),          // Malaysia
        "MV": (-0.7, 7.1, 72.6, 73.8),          // Maldives
        "MN": (41.6, 52.2, 87.7, 119.9),        // Mongolia
        "MM": (9.8, 28.5, 92.2, 101.2),         // Myanmar
        "NP": (26.3, 30.4, 80.1, 88.2),         // Nepal
        "KP": (37.7, 43.0, 124.3, 130.7),       // North Korea
        "OM": (16.6, 26.4, 51.9, 59.8),         // Oman
        "PK": (23.7, 37.1, 60.9, 77.8),         // Pakistan
        "PS": (31.2, 32.5, 34.2, 35.6),         // Palestine
        "PH": (4.6, 21.1, 116.9, 126.6),        // Philippines
        "QA": (24.5, 26.2, 50.7, 51.7),         // Qatar
        "SA": (16.4, 32.2, 34.5, 55.7),         // Saudi Arabia
        "SG": (1.2, 1.5, 103.6, 104.0),         // Singapore
        "KR": (33.1, 38.6, 124.6, 131.9),       // South Korea
        "LK": (5.9, 9.8, 79.7, 81.9),           // Sri Lanka
        "SY": (32.3, 37.3, 35.7, 42.4),         // Syria
        "TW": (21.9, 25.3, 120.0, 122.0),       // Taiwan
        "TJ": (36.7, 41.0, 67.4, 75.1),         // Tajikistan
        "TH": (5.6, 20.5, 97.3, 105.6),         // Thailand
        "TL": (-9.5, -8.1, 124.0, 127.3),       // Timor-Leste
        "TR": (36.0, 42.1, 26.0, 45.0),         // Turkey
        "TM": (35.1, 42.8, 52.5, 66.7),         // Turkmenistan
        "AE": (22.6, 26.1, 51.6, 56.4),         // United Arab Emirates
        "UZ": (37.2, 45.6, 55.9, 73.1),         // Uzbekistan
        "VN": (8.6, 23.4, 102.1, 109.5),        // Vietnam
        "YE": (12.1, 19.0, 42.5, 54.5),         // Yemen
        
        // Oceania (14 countries)
        "AU": (-43.6, -10.1, 113.3, 153.6),     // Australia
        "FJ": (-20.7, -12.5, 177.0, 180.0),     // Fiji
        "KI": (-11.4, 4.7, -157.5, 177.0),      // Kiribati
        "MH": (5.6, 14.6, 160.8, 172.0),        // Marshall Islands
        "FM": (1.0, 10.0, 138.0, 163.0),        // Micronesia
        "NR": (-0.6, -0.5, 166.9, 167.0),       // Nauru
        "NZ": (-52.6, -29.2, 166.5, 178.6),     // New Zealand
        "PW": (2.9, 8.1, 131.1, 134.7),         // Palau
        "PG": (-11.7, -1.0, 141.0, 156.0),      // Papua New Guinea
        "WS": (-14.1, -13.4, -172.8, -171.4),   // Samoa
        "SB": (-11.9, -6.6, 155.5, 167.0),      // Solomon Islands
        "TO": (-21.5, -15.6, -175.7, -173.9),   // Tonga
        "TV": (-10.8, -5.6, 176.1, 179.9),      // Tuvalu
        "VU": (-20.3, -13.1, 166.5, 170.2),     // Vanuatu
    ]
}

    
