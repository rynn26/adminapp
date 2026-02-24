using Postgrest.Attributes;
using Postgrest.Models;

namespace Dms.Api.Models;

[Table("documents")]
public class Document : BaseModel
{
    [PrimaryKey("id", false)]
    public string Id { get; set; } = null!;

    [Column("document_type_id")]
    public string? DocumentTypeId { get; set; }

    [Column("sub_category_id")]
    public string? SubCategoryId { get; set; }

    [Column("name")]
    public string Name { get; set; } = null!;

    [Column("type")]
    public string Type { get; set; } = "pdf";

    [Column("status")]
    public string Status { get; set; } = "Pending";

    [Column("file_url")]
    public string? FileUrl { get; set; }

    [Column("description")]
    public string? Description { get; set; }

    [Column("uploaded_at")]
    public DateTime UploadedAt { get; set; }

    [Column("uploaded_by")]
    public string? UploadedBy { get; set; }

    [Column("rejection_notes")]
    public string? RejectionNotes { get; set; }

    [Column("department")]
    public string? Department { get; set; }

    [Column("expiry_date")]
    public DateTime? ExpiryDate { get; set; }

    [Column("is_ai_verified")]
    public bool IsAiVerified { get; set; }

    [Column("ai_ground_truth")]
    public string? AiGroundTruth { get; set; }
}
