import { useState, useEffect } from 'react'
import { useTranslation } from 'react-i18next'
import { Loader2, Building, Star, MapPin, Smartphone, Mail, CalendarDays } from 'lucide-react'
import { getTenantMatchesPaginated, getMatchesForFlatPaginated } from '@/lib/api'
import toast from 'react-hot-toast'

interface MatchListProps {
  type: 'tenant' | 'flat' // 'tenant' for showing flats, 'flat' for showing tenants
  parentId: string
}

const ITEMS_PER_PAGE = 20

export function MatchList({ type, parentId }: MatchListProps) {
  const { t } = useTranslation()
  const [matches, setMatches] = useState<any[]>([])
  const [currentPage, setCurrentPage] = useState(1)
  const [total, setTotal] = useState(0)
  const [hasMore, setHasMore] = useState(true)
  const [isLoading, setIsLoading] = useState(false)
  const [initialLoad, setInitialLoad] = useState(true)

  const formatCurrency = (amount: number) => {
    return new Intl.NumberFormat('en-IN', {
      maximumFractionDigits: 0,
    }).format(amount)
  }

  const formatFacing = (facing: string | null): string => {
    if (!facing) return '-'
    const facingMap: Record<string, string> = {
      'N': 'North', 'S': 'South', 'E': 'East', 'W': 'West',
      'NE': 'Northeast', 'NW': 'Northwest', 'SE': 'Southeast', 'SW': 'Southwest',
    }
    return facingMap[facing] || facing
  }

  useEffect(() => {
    if (parentId) {
      loadMatches(1, true)
    }
  }, [parentId, type])

  const loadMatches = async (page: number, reset: boolean = false) => {
    setIsLoading(true)
    try {
      let result
      if (type === 'tenant') {
        result = await getTenantMatchesPaginated(parentId, page, ITEMS_PER_PAGE)
      } else {
        result = await getMatchesForFlatPaginated(parentId, page, ITEMS_PER_PAGE)
      }

      setMatches(prev => (reset ? result.matches : [...prev, ...result.matches]))
      setTotal(result.total)
      setHasMore(result.hasMore)
      setCurrentPage(page)
    } catch (error) {
      console.error(`Failed to load ${type} matches:`, error)
      toast.error('Failed to load matches')
    } finally {
      setIsLoading(false)
      setInitialLoad(false)
    }
  }

  const handleLoadMore = () => {
    loadMatches(currentPage + 1)
  }

  // Render for tenant matches (showing flats)
  const renderFlatMatch = (match: any) => {
    // Use flat_* prefixed fields from the API response
    const flatNo = match.flat_no || 'N/A'
    const bhkType = match.flat_bhk || match.bhk_type || '-'
    const rent = match.flat_rent || match.rent || 0
    const sft = match.flat_sft || match.sft || '-'
    const facing = match.flat_facing || match.facing || null
    const location = match.flat_location || match.location || ''
    const communityName = match.community_name || ''
    const available = match.flat_available !== undefined ? match.flat_available : (match.available !== undefined ? match.available : true)

    // Owner information - check metadata or direct fields
    const ownerName = match.owner_name || match.metadata?.owner_name || ''
    const ownerNumber = match.owner_number || match.owner_phone || match.phone || match.metadata?.owner_number || match.metadata?.owner_phone || ''

    return (
      <div key={match.flat_id || match.id} className="bg-white rounded-lg p-3 border border-slate-200">
        <div className="flex items-center justify-between mb-1">
          <div className="flex items-center gap-2">
            <div className="w-7 h-7 bg-emerald-100 rounded-lg flex items-center justify-center">
              <Building className="w-4 h-4 text-emerald-600" />
            </div>
            <div>
              <p className="font-medium text-slate-900 text-sm">{flatNo}</p>
              <p className="text-xs text-slate-500">{bhkType} BHK</p>
            </div>
          </div>
          <div className={`px-2 py-1 rounded-full text-xs font-bold border ${match.match_score >= 70
            ? 'bg-emerald-100 text-emerald-700 border-emerald-200'
            : match.match_score >= 50
              ? 'bg-amber-100 text-amber-700 border-amber-200'
              : 'bg-red-100 text-red-700 border-red-200'
            }`}>
            <Star className="w-3 h-3 inline mr-1" />{match.match_score}%
          </div>
        </div>
        <div className="mt-2 space-y-2">
          <div className="flex items-center justify-between text-xs">
            <span className="font-medium text-slate-900">{formatCurrency(rent)}/mo</span>
            {(location || communityName) && (
              <span className="flex items-center gap-1 text-slate-600 truncate max-w-[50%]">
                <MapPin className="w-3 h-3 flex-shrink-0" />
                <span className="truncate">{location || communityName}</span>
              </span>
            )}
          </div>
          <div className="grid grid-cols-2 gap-2 text-xs text-slate-500">
            <div>
              <span className="text-slate-400">{t('properties.size')}:</span>
              <span className="ml-1 font-medium text-slate-700">{sft}</span>
            </div>
            <div>
              <span className="text-slate-400">{t('properties.facing')}:</span>
              <span className="ml-1 font-medium text-slate-700">{formatFacing(facing)}</span>
            </div>
            <div>
              <span className="text-slate-400">{t('properties.available')}:</span>
              <span className={`ml-1 font-medium ${available ? 'text-green-600' : 'text-red-600'}`}>
                {available ? t('common.yes') : t('common.no')}
              </span>
            </div>
            {communityName && (
              <div>
                <span className="text-slate-400">Community:</span>
                <span className="ml-1 font-medium text-slate-700 truncate block">{communityName}</span>
              </div>
            )}
          </div>

          {/* Owner Information */}
          {(ownerName || ownerNumber) && (
            <div className="pt-2 border-t border-slate-100">
              <div className="text-xs font-semibold text-slate-700 mb-1">Owner Details</div>
              <div className="grid grid-cols-2 gap-2 text-xs text-slate-500">
                {ownerName && (
                  <div>
                    <span className="text-slate-400">{t('properties.owner')}:</span>
                    <span className="ml-1 font-medium text-slate-700">{ownerName}</span>
                  </div>
                )}
                {ownerNumber && (
                  <div className="flex items-center gap-1">
                    <Smartphone className="w-3 h-3 text-slate-400" />
                    <span className="text-slate-400">{t('properties.phone')}:</span>
                    <a href={`tel:${ownerNumber}`} className="ml-1 font-medium text-indigo-600 hover:underline">
                      {ownerNumber}
                    </a>
                  </div>
                )}
              </div>
            </div>
          )}
        </div>
      </div>
    )
  }

  // Render for flat matches (showing tenants)
  const renderTenantMatch = (match: any) => {
    // Use tenant_* prefixed fields from the API response
    const tenantName = match.tenant_name || match.name || 'N/A'
    const bhkType = match.tenant_bhk || match.bhk_type || '-'
    const phone = match.tenant_phone || match.phone || ''
    const email = match.tenant_email || match.email || ''
    const budgetMin = match.budget_min || 0
    const budgetMax = match.budget_max || 0
    const occupation = match.occupation || ''
    const preferredLocations = match.tenant_locations || match.preferred_locations || []
    const moveInDate = match.tenant_move_in || match.move_in_date || ''
    const petFriendly = match.pet_friendly !== undefined ? match.pet_friendly : false
    const tenantType = match.tenant_type || ''
    const furnishingPref = match.tenant_furnishing_pref || match.furnishing_type || ''
    const sftMin = match.sft_min || match.tenant_sft_min || 0
    const sftMax = match.sft_max || match.tenant_sft_max || 0

    const formatDate = (date: string | null) => {
      if (!date) return 'Flexible'
      try {
        return new Date(date).toLocaleDateString('en-IN', { day: 'numeric', month: 'short', year: 'numeric' })
      } catch {
        return date
      }
    }

    return (
      <div key={match.tenant_id || match.id} className="bg-white rounded-lg p-3 border border-slate-200">
        <div className="flex items-center justify-between mb-1">
          <div className="flex items-center gap-2">
            <div className="w-7 h-7 bg-indigo-500 rounded-lg flex items-center justify-center text-white text-xs font-bold">
              {tenantName.charAt(0).toUpperCase()}
            </div>
            <div>
              <p className="font-medium text-slate-900 text-sm">{tenantName}</p>
              <p className="text-xs text-slate-500">{bhkType} BHK</p>
            </div>
          </div>
          <div className={`px-2 py-1 rounded-full text-xs font-bold border ${match.match_score >= 70
            ? 'bg-emerald-100 text-emerald-700 border-emerald-200'
            : match.match_score >= 50
              ? 'bg-amber-100 text-amber-700 border-amber-200'
              : 'bg-red-100 text-red-700 border-red-200'
            }`}>
            <Star className="w-3 h-3 inline mr-1" />{match.match_score}%
          </div>
        </div>
        <div className="mt-2 space-y-2">
          {/* Contact Information */}
          {(phone || email) && (
            <div className="flex flex-col gap-1 text-xs text-slate-500">
              {phone && (
                <div className="flex items-center gap-1">
                  <Smartphone className="w-3 h-3 text-slate-400" />
                  <a href={`tel:${phone}`} className="text-indigo-600 hover:underline">{phone}</a>
                </div>
              )}
              {email && (
                <div className="flex items-center gap-1">
                  <Mail className="w-3 h-3 text-slate-400" />
                  <a href={`mailto:${email}`} className="text-indigo-600 hover:underline truncate">{email}</a>
                </div>
              )}
            </div>
          )}

          {/* Budget and Requirements */}
          <div className="grid grid-cols-2 gap-2 text-xs text-slate-500">
            <div>
              <span className="text-slate-400">{t('leads.budget')}:</span>
              <span className="ml-1 font-medium text-slate-700">
                {budgetMin > 0 && budgetMax > 0 ? (
                  <>₹{formatCurrency(budgetMin)} - ₹{formatCurrency(budgetMax)}</>
                ) : (
                  '-'
                )}
              </span>
            </div>
            {(sftMin > 0 || sftMax > 0) && (
              <div>
                <span className="text-slate-400">{t('leads.area')}:</span>
                <span className="ml-1 font-medium text-slate-700">
                  {sftMin > 0 && sftMax > 0 ? `${sftMin} - ${sftMax} sqft` : sftMin > 0 ? `${sftMin}+ sqft` : `${sftMax} sqft`}
                </span>
              </div>
            )}
            {occupation && (
              <div>
                <span className="text-slate-400">{t('leads.occupation')}:</span>
                <span className="ml-1 font-medium text-slate-700">{occupation}</span>
              </div>
            )}
            {tenantType && (
              <div>
                <span className="text-slate-400">{t('leads.type')}:</span>
                <span className="ml-1 font-medium text-slate-700 capitalize">{tenantType}</span>
              </div>
            )}
          </div>

          {/* Preferred Locations */}
          {preferredLocations && preferredLocations.length > 0 && (
            <div className="text-xs">
              <span className="text-slate-400">Preferred Locations:</span>
              <div className="flex flex-wrap gap-1 mt-1">
                {preferredLocations.map((loc: string, idx: number) => (
                  <span key={idx} className="px-2 py-0.5 bg-slate-100 text-slate-700 rounded-full text-xs">
                    {loc}
                  </span>
                ))}
              </div>
            </div>
          )}

          {/* Additional Details */}
          <div className="grid grid-cols-2 gap-2 text-xs text-slate-500">
            {moveInDate && (
              <div className="flex items-center gap-1">
                <CalendarDays className="w-3 h-3 text-slate-400" />
                <span className="text-slate-400">{t('leads.move_in')}:</span>
                <span className="ml-1 font-medium text-slate-700">{formatDate(moveInDate)}</span>
              </div>
            )}
            {furnishingPref && (
              <div>
                <span className="text-slate-400">{t('leads.furnishing')}:</span>
                <span className="ml-1 font-medium text-slate-700 capitalize">{furnishingPref.replace('_', ' ')}</span>
              </div>
            )}
            {petFriendly && (
              <div className="col-span-2">
                <span className="px-2 py-0.5 bg-green-50 text-green-700 rounded-full text-xs">🐾 {t('leads.pet_friendly')}</span>
              </div>
            )}
          </div>
        </div>
      </div>
    )
  }

  if (total === 0 && initialLoad) {
    return null // Don't show anything if no matches on initial load
  }

  return (
    <div className="space-y-3">
      {matches.length > 0 ? (
        matches.map(match => (
          type === 'tenant' ? renderFlatMatch(match) : renderTenantMatch(match)
        ))
      ) : (
        !isLoading && <p className="text-sm text-slate-500 text-center">{t('dashboard.no_matches')}</p>
      )}

      {isLoading && (
        <div className="flex items-center justify-center py-4">
          <Loader2 className="w-5 h-5 animate-spin text-indigo-600" />
          <span className="ml-2 text-sm text-slate-500">{t('common.loading')}</span>
        </div>
      )}

      {hasMore && !isLoading && (
        <button
          onClick={handleLoadMore}
          className="w-full mt-4 px-4 py-2 text-sm font-medium text-indigo-600 bg-indigo-50 border border-indigo-200 rounded-lg hover:bg-indigo-100 transition-colors"
        >
          {t('dashboard.load_more')} ({total - matches.length} remaining)
        </button>
      )}
    </div>
  )
}

