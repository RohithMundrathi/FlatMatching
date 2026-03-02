/**
 * Pagination and Search Utilities
 */

export interface PaginationState {
  currentPage: number
  itemsPerPage: number
  totalItems: number
  totalPages: number
}

export interface PaginatedResult<T> {
  items: T[]
  pagination: PaginationState
}

/**
 * Calculate pagination values
 */
export const calculatePagination = (
  totalItems: number,
  currentPage: number,
  itemsPerPage: number
): PaginationState => {
  const totalPages = Math.ceil(totalItems / itemsPerPage)
  const validPage = Math.max(1, Math.min(currentPage, totalPages || 1))

  return {
    currentPage: validPage,
    itemsPerPage,
    totalItems,
    totalPages,
  }
}

/**
 * Paginate array
 */
export const paginateArray = <T>(
  items: T[],
  currentPage: number,
  itemsPerPage: number
): PaginatedResult<T> => {
  const pagination = calculatePagination(items.length, currentPage, itemsPerPage)
  const startIndex = (pagination.currentPage - 1) * itemsPerPage
  const endIndex = startIndex + itemsPerPage
  const paginatedItems = items.slice(startIndex, endIndex)

  return {
    items: paginatedItems,
    pagination,
  }
}

/**
 * Search and filter items
 */
export const searchItems = <T extends Record<string, any>>(
  items: T[],
  searchTerm: string,
  searchFields: (keyof T)[]
): T[] => {
  if (!searchTerm.trim()) return items

  const lowerSearchTerm = searchTerm.toLowerCase()

  return items.filter((item) =>
    searchFields.some((field) => {
      const value = item[field]
      if (value === null || value === undefined) return false

      // Handle arrays
      if (Array.isArray(value)) {
        return value.some((v: any) => String(v).toLowerCase().includes(lowerSearchTerm))
      }

      // Handle objects
      if (typeof value === 'object') {
        return JSON.stringify(value).toLowerCase().includes(lowerSearchTerm)
      }

      // Handle primitives
      return String(value).toLowerCase().includes(lowerSearchTerm)
    })
  )
}

/**
 * Search and paginate
 */
export const searchAndPaginate = <T extends Record<string, any>>(
  items: T[],
  searchTerm: string,
  searchFields: (keyof T)[],
  currentPage: number,
  itemsPerPage: number
): PaginatedResult<T> => {
  const filteredItems = searchItems(items, searchTerm, searchFields)
  return paginateArray(filteredItems, currentPage, itemsPerPage)
}

/**
 * Get page range for display
 */
export const getPageRange = (
  currentPage: number,
  totalPages: number,
  maxButtons: number = 5
): number[] => {
  const pages: number[] = []
  let startPage = Math.max(1, currentPage - Math.floor(maxButtons / 2))
  let endPage = Math.min(totalPages, startPage + maxButtons - 1)

  // Adjust if we're near the end
  if (endPage - startPage + 1 < maxButtons) {
    startPage = Math.max(1, endPage - maxButtons + 1)
  }

  for (let i = startPage; i <= endPage; i++) {
    pages.push(i)
  }

  return pages
}

