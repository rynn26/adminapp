using Postgrest.Attributes;
using Postgrest.Models;

namespace Dms.Api.Models;

[Table("document_versions")]
public class DocumentVersion : BaseModel
{
    [PrimaryKey("id", false)]
    public string Id { get; set; } = null!;

    [Column("document_id")]
    public string DocumentId { get; set; } = null!;

    [Column("file_url")]
    public string? FileUrl { get; set; }

    [Column("version_number")]
    public int VersionNumber { get; set; }

    [Column("uploaded_by")]
    public string? UploadedBy { get; set; }

    [Column("created_at")]
    public DateTime CreatedAt { get; set; }
}
