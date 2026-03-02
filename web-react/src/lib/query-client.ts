import { QueryClient } from '@tanstack/react-query'

/**
 * Creates a configured QueryClient instance for the application.
 * 
 * Configuration:
 * - staleTime: 5 minutes - Data is considered fresh for this duration
 * - gcTime: 10 minutes - Unused data remains in cache for this duration
 * - retry: 1 - Retry failed requests once before showing error
 * - refetchOnWindowFocus: false - Don't refetch when user returns to tab
 */
export function createQueryClient(): QueryClient {
    return new QueryClient({
        defaultOptions: {
            queries: {
                staleTime: 5 * 60 * 1000, // 5 minutes
                gcTime: 10 * 60 * 1000, // 10 minutes (formerly cacheTime)
                retry: 1,
                refetchOnWindowFocus: false,
                refetchOnMount: true,
            },
            mutations: {
                retry: 0,
            },
        },
    })
}

// Singleton instance for the app
export const queryClient = createQueryClient()
