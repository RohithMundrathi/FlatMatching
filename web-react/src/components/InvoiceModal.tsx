import React, { useRef, useState } from 'react'
import { X, Printer, Download, FileText, CheckCircle2, Share2, Building, MapPin, Loader2 } from 'lucide-react'
import { Button } from './ui/button'
import { useTranslation } from 'react-i18next'
import html2pdf from 'html2pdf.js'
import { toast } from 'react-hot-toast'

interface GstDetails {
    gst_number: string
    company_name: string
    company_address: string
    state_code: string
    is_gst_enabled: boolean
}

interface InvoiceModalProps {
    deal: {
        tenantName: string
        propertyInfo: string
        rentAmount: number
        closedDate: string
    }
    agentGst: GstDetails
    onClose: () => void
}

export function InvoiceModal({ deal, agentGst, onClose }: InvoiceModalProps) {
    const { t } = useTranslation()
    const invoiceRef = useRef<HTMLDivElement>(null)
    const [isSharing, setIsSharing] = useState(false)

    const handlePrint = () => {
        const printContent = invoiceRef.current
        const windowUrl = 'about:blank'
        const uniqueName = new Date().getTime()
        const windowName = 'Print' + uniqueName
        const printWindow = window.open(windowUrl, windowName, 'left=50000,top=50000,width=0,height=0')

        if (!printWindow) return

        printWindow.document.write(`
      <html>
        <head>
          <title>Invoice - ${deal.tenantName}</title>
          <script src="https://cdn.tailwindcss.com"></script>
          <style>
            @page {
              size: A4;
              margin: 10mm; /* Minimal margin to prevent blank second pages */
            }
            body { 
              padding: 0; 
              margin: 0; 
              -webkit-print-color-adjust: exact;
              print-color-adjust: exact;
            }
            .no-print { display: none; }
          </style>
        </head>
        <body>
          <div class="p-8 h-full max-h-[277mm] flex flex-col justify-between overflow-hidden">
            ${printContent?.innerHTML}
          </div>
          <script>
            setTimeout(() => {
              window.print();
              window.close();
            }, 500);
          </script>
        </body>
      </html>
    `)
        printWindow.document.close()
    }

    const handleShare = async () => {
        if (!invoiceRef.current) return

        setIsSharing(true)
        try {
            const element = invoiceRef.current
            const opt = {
                margin: 0,
                filename: `Invoice-${deal.tenantName.replace(/\s+/g, '_')}.pdf`,
                image: { type: 'jpeg', quality: 0.98 },
                html2canvas: {
                    scale: 2,
                    useCORS: true,
                    logging: false,
                    letterRendering: true
                },
                jsPDF: { unit: 'mm', format: 'a4', orientation: 'portrait' }
            };

            // Generate PDF as blob
            // @ts-ignore
            const pdfBlob = await html2pdf().from(element).set(opt).output('blob')
            const fileName = `Invoice-${deal.tenantName.replace(/\s+/g, '_')}.pdf`
            const file = new File([pdfBlob], fileName, { type: 'application/pdf' })

            // Use Web Share API if possible (mobile)
            if (navigator.share && navigator.canShare && navigator.canShare({ files: [file] })) {
                await navigator.share({
                    files: [file],
                    title: t('invoice.tax_invoice'),
                    text: t('invoice.verified'),
                })
            } else {
                // Desktop Fallback: Download + WhatsApp Web instruction
                const url = URL.createObjectURL(pdfBlob)
                const link = document.createElement('a')
                link.href = url
                link.download = fileName
                document.body.appendChild(link)
                link.click()
                document.body.removeChild(link)
                URL.revokeObjectURL(url)

                toast.success("PDF Downloaded. Please attach it to WhatsApp manually.")

                // Also open WhatsApp with a helpful text
                const text = `Hi, I've just downloaded the PDF invoice for ${deal.propertyInfo}. Sending it to you now.`
                const whatsappUrl = `https://wa.me/?text=${encodeURIComponent(text)}`
                window.open(whatsappUrl, '_blank')
            }
        } catch (error) {
            console.error('Sharing failed', error)
            toast.error("Failed to generate PDF")
        } finally {
            setIsSharing(false)
        }
    }

    const commissionAmount = deal.rentAmount // Assuming 1 month rent as commission
    const gstRate = 18
    const baseAmount = commissionAmount / (1 + gstRate / 100)
    const gstAmount = commissionAmount - baseAmount
    const cgst = gstAmount / 2
    const sgst = gstAmount / 2

    const invoiceNumber = `INV-${new Date().getFullYear()}-${Math.floor(1000 + Math.random() * 9000)}`

    return (
        <div className="fixed inset-0 z-[60] flex items-stretch sm:items-center justify-center">
            <div className="absolute inset-0 bg-slate-900/40 backdrop-blur-md hidden sm:block" onClick={onClose} />

            <div className="relative w-full h-full sm:h-auto sm:max-h-[92vh] sm:max-w-5xl bg-white sm:rounded-3xl shadow-2xl flex flex-col overflow-hidden transition-all">

                {/* Professional Header - Compacted for Mobile */}
                <div className="px-4 sm:px-8 py-3 sm:py-6 border-b border-slate-100 flex flex-col sm:flex-row gap-3 sm:items-center justify-between bg-white shrink-0">
                    <div className="flex items-center justify-between w-full sm:w-auto">
                        <div className="flex items-center gap-3">
                            <div className="w-9 h-9 sm:w-12 sm:h-12 bg-indigo-600 rounded-lg sm:rounded-xl flex items-center justify-center shadow-lg shadow-indigo-100 shrink-0">
                                <FileText className="w-5 h-5 sm:w-6 sm:h-6 text-white" />
                            </div>
                            <div className="min-w-0">
                                <h2 className="text-sm sm:text-xl font-black text-slate-900 tracking-tight truncate">{t('invoice.tax_invoice')}</h2>
                                <p className="text-[10px] sm:block hidden font-bold text-slate-500 uppercase tracking-widest truncate">{t('invoice.verified')}</p>
                            </div>
                        </div>
                        <button
                            onClick={onClose}
                            className="sm:hidden p-2 hover:bg-slate-100 rounded-lg transition-colors"
                        >
                            <X className="w-5 h-5 text-slate-500" />
                        </button>
                    </div>

                    <div className="flex items-center gap-2 sm:gap-3 w-full sm:w-auto">
                        <Button
                            onClick={handleShare}
                            disabled={isSharing}
                            variant="outline"
                            size="sm"
                            className="flex-1 sm:flex-none h-9 sm:h-11 px-4 gap-2 text-xs sm:text-sm font-bold border-indigo-100 text-indigo-600 hover:bg-indigo-50 rounded-xl transition-all shadow-sm"
                        >
                            {isSharing ? <Loader2 className="w-4 h-4 animate-spin" /> : <Share2 className="w-4 h-4" />}
                            <span>{t('invoice.share')}</span>
                        </Button>
                        <Button
                            onClick={handlePrint}
                            variant="default"
                            size="sm"
                            className="flex-1 sm:flex-none bg-slate-900 hover:bg-slate-800 text-white h-9 sm:h-11 px-4 sm:px-6 gap-2 text-xs sm:text-sm font-bold rounded-xl transition-all shadow-lg shadow-slate-200"
                        >
                            <Printer className="w-4 h-4" />
                            <span>{t('deals.view_invoice')}</span>
                        </Button>
                        <button
                            onClick={onClose}
                            className="hidden sm:flex p-2.5 hover:bg-slate-100 rounded-xl transition-colors shrink-0 group"
                        >
                            <X className="w-5 h-5 text-slate-400 group-hover:text-slate-600" />
                        </button>
                    </div>
                </div>

                {/* Professional Invoice Body */}
                <div className="flex-1 overflow-auto bg-slate-50 sm:p-12 flex justify-center items-start overflow-x-hidden">
                    <div
                        ref={invoiceRef}
                        className="bg-white shadow-none sm:shadow-[0_0_50px_-12px_rgba(0,0,0,0.12)] border-x-0 sm:border border-slate-100 relative"
                        style={{
                            width: '210mm',
                            minHeight: '297mm',
                            transformOrigin: 'top center',
                            scale: 'var(--invoice-scale, 1)'
                        }}
                    >
                        <style>{`
                            :root { --invoice-scale: 1; }
                            @media (max-width: 210mm) {
                                :root {
                                    --invoice-scale: calc(100vw / 210mm);
                                }
                            }
                        `}</style>

                        {/* Top Branding Bar */}
                        <div className="h-2 w-full bg-indigo-600" />

                        <div className="p-16">
                            {/* Header Section */}
                            <div className="flex justify-between items-start mb-16">
                                <div className="space-y-6">
                                    <div>
                                        <div className="flex items-center gap-3 mb-4">
                                            <div className="w-8 h-8 bg-indigo-600 rounded-lg flex items-center justify-center">
                                                <Building className="w-5 h-5 text-white" />
                                            </div>
                                            <span className="text-xl font-black text-slate-900 uppercase tracking-tighter">
                                                {agentGst?.company_name || 'YOUR COMPANY NAME'}
                                            </span>
                                        </div>
                                        <div className="text-[13px] text-slate-500 space-y-1.5 leading-relaxed max-w-sm">
                                            <p className="flex items-start gap-2">
                                                <MapPin className="w-4 h-4 text-slate-400 mt-0.5" />
                                                <span>{agentGst?.company_address || 'Company Address Line 1, City, State, ZIP'}</span>
                                            </p>
                                            <div className="flex gap-6 mt-4 pt-4 border-t border-slate-100">
                                                <div>
                                                    <p className="text-[10px] font-bold text-slate-400 uppercase tracking-widest">{t('invoice.gstin')}</p>
                                                    <p className="font-bold text-slate-900">{agentGst?.gst_number || 'N/A'}</p>
                                                </div>
                                                <div>
                                                    <p className="text-[10px] font-bold text-slate-400 uppercase tracking-widest">{t('invoice.state_code')}</p>
                                                    <p className="font-bold text-slate-900">{agentGst?.state_code || 'N/A'}</p>
                                                </div>
                                            </div>
                                        </div>
                                    </div>
                                </div>

                                <div className="text-right">
                                    <h1 className="text-6xl font-black text-slate-100 uppercase leading-none mb-6">{t('invoice.title')}</h1>
                                    <div className="inline-block bg-slate-50 border border-slate-100 rounded-2xl p-6 text-right shadow-sm">
                                        <div className="space-y-4">
                                            <div>
                                                <p className="text-[10px] font-bold text-slate-400 uppercase tracking-widest">{t('invoice.number')}</p>
                                                <p className="text-lg font-black text-slate-900">{invoiceNumber}</p>
                                            </div>
                                            <div className="h-px bg-slate-200" />
                                            <div>
                                                <p className="text-[10px] font-bold text-slate-400 uppercase tracking-widest">{t('invoice.date')}</p>
                                                <p className="font-bold text-slate-700">{new Date(deal.closedDate).toLocaleDateString('en-GB', { day: '2-digit', month: 'short', year: 'numeric' })}</p>
                                            </div>
                                        </div>
                                    </div>
                                </div>
                            </div>

                            <div className="grid grid-cols-2 gap-20 mb-16">
                                <div className="space-y-6">
                                    <div>
                                        <h3 className="text-[11px] font-black text-indigo-600 uppercase tracking-[0.2em] mb-4 flex items-center gap-2">
                                            <div className="w-1.5 h-1.5 rounded-full bg-indigo-600" />
                                            {t('invoice.bill_to')}
                                        </h3>
                                        <div className="pl-3 border-l-2 border-slate-100">
                                            <p className="text-2xl font-black text-slate-900 mb-2">{deal.tenantName}</p>
                                            <p className="text-sm font-medium text-slate-500 leading-relaxed">
                                                {t('invoice.service_property')}<br />
                                                <span className="text-slate-700 font-bold">{deal.propertyInfo}</span>
                                            </p>
                                        </div>
                                    </div>
                                </div>
                                <div className="relative">
                                    {/* Status Stamp */}
                                    <div className="absolute -top-10 -right-6 rotate-[-12deg] opacity-[0.08] pointer-events-none select-none no-print">
                                        <CheckCircle2 className="w-48 h-48 text-emerald-600" />
                                    </div>
                                    <div className="bg-indigo-600 rounded-[2rem] p-8 text-white shadow-xl shadow-indigo-100 relative overflow-hidden">
                                        <div className="absolute top-0 right-0 w-32 h-32 bg-white/10 rounded-full -mr-16 -mt-16 blur-3xl" />
                                        <p className="text-[10px] font-bold text-indigo-200 uppercase tracking-widest mb-2">{t('invoice.total_payable')}</p>
                                        <p className="text-5xl font-black tracking-tighter">₹{deal.rentAmount.toLocaleString('en-IN')}</p>
                                        <div className="mt-6 flex items-center gap-2 text-[10px] font-bold uppercase tracking-widest text-indigo-100">
                                            <div className="w-2 h-2 rounded-full bg-emerald-400" />
                                            {t('invoice.status_paid')}
                                        </div>
                                    </div>
                                </div>
                            </div>

                            {/* Professional Table */}
                            <div className="mb-16">
                                <table className="w-full border-collapse">
                                    <thead>
                                        <tr className="bg-slate-900 text-white">
                                            <th className="py-5 px-6 text-[11px] font-black uppercase tracking-widest text-left rounded-tl-xl">{t('invoice.table_description')}</th>
                                            <th className="py-5 px-6 text-[11px] font-black uppercase tracking-widest text-left">{t('invoice.table_sac')}</th>
                                            <th className="py-5 px-6 text-[11px] font-black uppercase tracking-widest text-right rounded-tr-xl">{t('invoice.table_total')}</th>
                                        </tr>
                                    </thead>
                                    <tbody className="text-slate-700">
                                        <tr className="border-b border-slate-100 hover:bg-slate-50 transition-colors">
                                            <td className="py-8 px-6">
                                                <p className="text-lg font-black text-slate-900 mb-1">{t('invoice.service_name')}</p>
                                                <p className="text-[13px] text-slate-500">{t('invoice.service_desc', { property: deal.propertyInfo })}</p>
                                            </td>
                                            <td className="py-8 px-6 font-mono text-xs font-bold text-slate-400 underline decoration-slate-200 decoration-2 underline-offset-4">997222</td>
                                            <td className="py-8 px-6 text-right font-black text-slate-900 text-lg">₹{baseAmount.toLocaleString('en-IN', { maximumFractionDigits: 2 })}</td>
                                        </tr>
                                    </tbody>
                                </table>
                            </div>

                            {/* Summary Section */}
                            <div className="flex justify-between items-start">
                                <div className="max-w-xs space-y-4">
                                    <div>
                                        <p className="text-[10px] font-black text-slate-400 uppercase tracking-[0.2em] mb-4">{t('invoice.payment_verification')}</p>
                                        <div className="flex items-center gap-4 bg-slate-50 p-4 rounded-2xl border border-slate-100 shadow-sm">
                                            <div className="w-16 h-16 bg-white border border-slate-200 rounded-xl flex items-center justify-center p-2">
                                                {/* Placeholder QR */}
                                                <div className="w-full h-full bg-slate-50 rounded grid grid-cols-4 grid-rows-4 gap-0.5 overflow-hidden p-1 opacity-20">
                                                    {[...Array(16)].map((_, i) => (
                                                        <div key={i} className={`bg-slate-900 ${i % 3 === 0 ? 'opacity-100' : 'opacity-0'}`} />
                                                    ))}
                                                </div>
                                            </div>
                                            <p className="text-[10px] text-slate-500 leading-relaxed font-medium">
                                                {t('invoice.scan_verify')}<br />
                                                <span className="text-indigo-600 font-bold underline cursor-pointer">{t('invoice.verify_online')}</span>
                                            </p>
                                        </div>
                                    </div>
                                </div>

                                <div className="w-80 space-y-4 pt-4">
                                    <div className="flex justify-between items-center text-sm px-4">
                                        <span className="font-bold text-slate-400 uppercase tracking-widest text-[10px]">{t('invoice.taxable_amount')}</span>
                                        <span className="font-bold text-slate-900">₹{baseAmount.toLocaleString('en-IN', { maximumFractionDigits: 2 })}</span>
                                    </div>
                                    <div className="flex justify-between items-center text-sm px-4">
                                        <span className="font-bold text-slate-400 uppercase tracking-widest text-[10px]">{t('invoice.cgst')}</span>
                                        <span className="font-bold text-slate-900">₹{cgst.toLocaleString('en-IN', { maximumFractionDigits: 2 })}</span>
                                    </div>
                                    <div className="flex justify-between items-center text-sm px-4">
                                        <span className="font-bold text-slate-400 uppercase tracking-widest text-[10px]">{t('invoice.sgst')}</span>
                                        <span className="font-bold text-slate-900">₹{sgst.toLocaleString('en-IN', { maximumFractionDigits: 2 })}</span>
                                    </div>
                                    <div className="h-px bg-slate-100 mx-4" />
                                    <div className="bg-slate-900 rounded-2xl p-6 flex justify-between items-center shadow-xl shadow-slate-200 transform translate-x-4">
                                        <span className="font-black text-white uppercase text-[11px] tracking-[0.3em]">{t('invoice.total')}</span>
                                        <span className="text-2xl font-black text-white">₹{deal.rentAmount.toLocaleString('en-IN')}</span>
                                    </div>
                                </div>
                            </div>

                            {/* Signature and Footer */}
                            <div className="mt-24 pt-16 border-t border-slate-100 flex justify-between items-end">
                                <div className="space-y-6">
                                    <div className="space-y-4">
                                        <p className="text-[11px] font-black text-slate-400 uppercase tracking-widest">{t('invoice.authorized_signatory')}</p>
                                        <div className="h-20 w-48 bg-slate-50/50 rounded-2xl flex items-center justify-center border border-slate-100 border-dashed">
                                            <span className="text-[13px] italic font-serif text-slate-300">{t('invoice.digital_signature')}</span>
                                        </div>
                                        <p className="text-[13px] font-bold text-slate-900">{agentGst?.company_name || 'Your Company Name'}</p>
                                    </div>
                                </div>
                                <div className="text-right max-w-sm">
                                    <p className="text-[11px] font-black text-slate-400 uppercase tracking-widest mb-4">{t('invoice.terms_title')}</p>
                                    <ul className="text-[10px] text-slate-400 space-y-1.5 leading-relaxed font-medium">
                                        <li>• {t('invoice.term1')}</li>
                                        <li>• {t('invoice.term2')}</li>
                                        <li>• {t('invoice.term3')}</li>
                                    </ul>
                                </div>
                            </div>
                        </div>

                        {/* Bottom Accent */}
                        <div className="absolute bottom-0 left-0 w-full h-1 bg-indigo-600/20" />
                    </div>
                </div>
            </div>
        </div>
    )
}
