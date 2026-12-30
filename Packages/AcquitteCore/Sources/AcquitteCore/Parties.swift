import Foundation

/// Personne physique ou SCI.
public enum LandlordKind: String, Codable, Sendable, CaseIterable {
    case person
    case sci
}

/// Une adresse en deux lignes : « 8 rue du Moulin », puis « 69003 Lyon ».
public struct PostalAddress: Codable, Hashable, Sendable {
    public var street: String
    public var city: String

    public init(street: String, city: String) {
        self.street = street
        self.city = city
    }

    /// Les lignes à imprimer, sans ligne vide.
    public var lines: [String] {
        (street.split(whereSeparator: \.isNewline).map(String.init) + [city])
            .map(\.trimmed)
            .filter { !$0.isEmpty }
    }

    /// « 69003 Lyon » → « Lyon », pour « Fait à Lyon ».
    public var cityName: String {
        city.trimmed.replacing(#/^\d{5}\s*/#, with: "")
    }
}

/// Le bailleur tel qu'il figure sur les documents.
public struct LandlordIdentity: Codable, Hashable, Sendable {
    public var name: String
    public var kind: LandlordKind
    public var address: PostalAddress

    public init(name: String, kind: LandlordKind, address: PostalAddress) {
        self.name = name
        self.kind = kind
        self.address = address
    }

    /// « Claire Vasseur », « SCI Les Tilleuls ». « SCI » n'est ajouté que s'il manque.
    public var displayName: String {
        let name = name.trimmed
        guard kind == .sci, !name.isEmpty, !name.lowercased().hasPrefix("sci ") else { return name }
        return "SCI \(name)"
    }
}
