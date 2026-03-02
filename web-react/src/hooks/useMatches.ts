import { useQuery, useInfiniteQuery } from '@tanstack/react-query'
import { useAuth } from '@/contexts/auth-context'
import { getAllMatches, getMatchesForFlat, getMatchesForTenant, getTenantMatchesPaginated, getMatchesForFlatPaginated } from '@/lib/api'

/**
 * Hook for fetching all matches for the current agent.
 */
export function useMatches(minScore: number = 50) {
    const { agentId } = useAuth()

    return useQuery({
        queryKey: ['matches', agentId, minScore],
        queryFn: getAllMatches,
        enabled: !!agentId,
        staleTime: 2 * 60 * 1000, // Matches are more dynamic, 2 min cache
    })
}

/**
 * Hook for fetching matches for a specific flat with pagination.
 */
export function useFlatMatches(flatId: string | null, enabled: boolean = true) {
    const { agentId } = useAuth()

    return useQuery({
        queryKey: ['matches', 'flat', flatId, agentId],
        queryFn: () => getMatchesForFlat(flatId!),
        enabled: !!agentId && !!flatId && enabled,
        staleTime: 2 * 60 * 1000,
    })
}

/**
 * Hook for fetching matches for a specific tenant with pagination.
 */
export function useTenantMatches(tenantId: string | null, enabled: boolean = true) {
    const { agentId } = useAuth()

    return useQuery({
        queryKey: ['matches', 'tenant', tenantId, agentId],
        queryFn: () => getMatchesForTenant(tenantId!),
        enabled: !!agentId && !!tenantId && enabled,
        staleTime: 2 * 60 * 1000,
    })
}

/**
 * Hook for infinite scrolling matches for a flat.
 */
export function useInfiniteFlatMatches(flatId: string | null, pageSize: number = 20) {
    const { agentId } = useAuth()

    return useInfiniteQuery({
        queryKey: ['matches', 'flat', 'infinite', flatId, agentId],
        queryFn: ({ pageParam = 1 }) => getMatchesForFlatPaginated(flatId!, pageParam, pageSize),
        getNextPageParam: (lastPage, allPages) =>
            lastPage.hasMore ? allPages.length + 1 : undefined,
        initialPageParam: 1,
        enabled: !!agentId && !!flatId,
    })
}

/**
 * Hook for infinite scrolling matches for a tenant.
 */
export function useInfiniteTenantMatches(tenantId: string | null, pageSize: number = 20) {
    const { agentId } = useAuth()

    return useInfiniteQuery({
        queryKey: ['matches', 'tenant', 'infinite', tenantId, agentId],
        queryFn: ({ pageParam = 1 }) => getTenantMatchesPaginated(tenantId!, pageParam, pageSize),
        getNextPageParam: (lastPage, allPages) =>
            lastPage.hasMore ? allPages.length + 1 : undefined,
        initialPageParam: 1,
        enabled: !!agentId && !!tenantId,
    })
}
