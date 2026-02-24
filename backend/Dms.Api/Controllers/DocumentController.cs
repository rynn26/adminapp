using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Dms.Api.Models;
using Dms.Api.Services;

namespace Dms.Api.Controllers;

[Authorize]
public class DocumentController : BaseController
{
    private readonly IAuditService _audit;

    public DocumentController(ISupabaseService supabaseService, IAuditService audit) : base(supabaseService) 
    { 
        _audit = audit;
    }

    [HttpDelete("{id}")]
    public async Task<IActionResult> DeleteDocument(string id)
    {
        // 1. Ambil info dokumen dulu sebelum dihapus (untuk audit log)
        var docResponse = await Supabase.From<Document>()
            .Where(x => x.Id == id)
            .Single();

        if (docResponse == null) return NotFound();

        // 2. CATAT NIAT: Kita catat SEBELUM hapus. 
        // Sekalipun DB gagal hapus, jejak digital "siapa mau hapus apa" sudah tersimpan.
        await _audit.LogAsync(
            "DELETE_DOCUMENT_ATTEMPT", 
            $"User {CurrentUserId} mencoba menghapus dokumen: {docResponse.Name} (ID: {id})",
            CurrentUserId
        );

        // 3. Eksekusi Hapus di DB
        await Supabase.From<Document>().Where(x => x.Id == id).Delete();

        // 4. Catat SUKSES
        await _audit.LogAsync(
            "DELETE_DOCUMENT_SUCCESS", 
            $"Dokumen {docResponse.Name} berhasil dihapus.",
            CurrentUserId
        );

        return NoContent();
    }

    [HttpGet("type/{documentTypeId}")]
    public async Task<IActionResult> GetDocumentsByType(string documentTypeId)
    {
        var response = await Supabase.From<Document>()
            .Where(x => x.DocumentTypeId == documentTypeId)
            .Order(x => x.UploadedAt, Postgrest.Constants.Ordering.Descending)
            .Get();

        return Ok(response.Models);
    }

    [HttpGet("recent")]
    public async Task<IActionResult> GetRecentDocuments([FromQuery] int limit = 5)
    {
        var response = await Supabase.From<Document>()
            .Order(x => x.UploadedAt, Postgrest.Constants.Ordering.Descending)
            .Limit(limit)
            .Get();

        return Ok(response.Models);
    }

    [HttpGet("search")]
    public async Task<IActionResult> SearchDocuments([FromQuery] string query)
    {
        var response = await Supabase.From<Document>()
            .Filter("name", Postgrest.Constants.Operator.ILike, $"%{query}%")
            .Order(x => x.UploadedAt, Postgrest.Constants.Ordering.Descending)
            .Get();

        return Ok(response.Models);
    }
}
