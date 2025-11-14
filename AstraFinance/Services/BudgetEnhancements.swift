import Foundation

/// Budget enhancements documentation and utilities
/// 
/// The Budget system already supports:
/// - Multiple budgets per user (via BudgetViewModel.budgets array)
/// - Category-specific budgets (via Budget.categoryId property)
/// - BudgetEditorView allows selecting categories or "All Spending"
///
/// This file provides additional utilities and documentation for budget management.

extension BudgetViewModel {
    /// Gets budgets filtered by category
    /// - Parameter categoryId: Optional category ID to filter by
    /// - Returns: Array of budgets for the specified category, or all budgets if nil
    func budgets(for categoryId: UUID?) -> [Budget] {
        if let categoryId = categoryId {
            return budgets.filter { $0.categoryId == categoryId }
        }
        return budgets.filter { $0.categoryId == nil }
    }
    
    /// Checks if a budget exists for a specific category
    /// - Parameter categoryId: Category ID to check
    /// - Returns: True if a budget exists for this category
    func hasBudget(for categoryId: UUID) -> Bool {
        return budgets.contains { $0.categoryId == categoryId }
    }
    
    /// Gets the total budget amount for a category
    /// - Parameter categoryId: Category ID
    /// - Returns: Total budget amount, or 0 if no budget exists
    func totalBudgetAmount(for categoryId: UUID) -> Int {
        return budgets(for: categoryId).reduce(0) { $0 + $1.amount }
    }
}

/// Budget validation utilities
enum BudgetValidation {
    /// Validates that a budget doesn't overlap with existing budgets for the same category
    /// - Parameters:
    ///   - budget: Budget to validate
    ///   - existingBudgets: Array of existing budgets
    /// - Returns: True if valid, false if overlaps
    static func validateNoOverlap(_ budget: Budget, existingBudgets: [Budget]) -> Bool {
        let sameCategoryBudgets = existingBudgets.filter { $0.categoryId == budget.categoryId && $0.id != budget.id }
        
        for existing in sameCategoryBudgets {
            // Check if date ranges overlap
            if budget.startDate <= existing.endDate && budget.endDate >= existing.startDate {
                return false
            }
        }
        
        return true
    }
    
    /// Validates budget amount is positive
    /// - Parameter amount: Budget amount in cents
    /// - Returns: True if valid
    static func validateAmount(_ amount: Int) -> Bool {
        return amount > 0
    }
    
    /// Validates date range
    /// - Parameters:
    ///   - startDate: Start date
    ///   - endDate: End date
    /// - Returns: True if valid
    static func validateDateRange(startDate: Date, endDate: Date) -> Bool {
        return startDate <= endDate
    }
}

