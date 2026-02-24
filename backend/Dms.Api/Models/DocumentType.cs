using Postgrest.Attributes;
using Postgrest.Models;

namespace Dms.Api.Models;

[Table("document_types")]
public class DocumentType : BaseModel
{
    [PrimaryKey("id", false)]
    public string Id { get; set; } = null!;

    [Column("sub_category_id")]
    public string SubCategoryId { get; set; } = null!;

    [Column("name")]
    public string Name { get; set; } = null!;

    [Column("description")]
    public string Description { get; set; } = "";

    [Column("sort_order")]
    public int SortOrder { get; set; }

    [Column("created_at")]
    public DateTime CreatedAt { get; set; }
}
