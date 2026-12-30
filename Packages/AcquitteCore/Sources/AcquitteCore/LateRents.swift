import Foundation

public extension Home {
    /// Les mois passés qui ne sont pas payés en entier, du plus ancien au plus récent.
    /// On ne remonte pas avant l'ajout du logement : l'app ne sait pas ce qui a été payé avant.
    func lateRents(before current: Period, month: (Period) -> RentMonth?) -> [RentMonth] {
        var late: [RentMonth] = []
        var period = trackedSince ?? current
        while period < current {
            if let rent = month(period), !rent.settlement.isFullyPaid { late.append(rent) }
            period = period.next
        }
        return late
    }
}
