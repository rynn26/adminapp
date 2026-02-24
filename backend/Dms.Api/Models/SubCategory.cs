using Postgrest.Attributes;
using Postgrest.Models;

namespace Dms.Api.Models;

[Table("sub_categories")]
public class SubCategory : BaseModel
{
    [PrimaryKey("id", false)]
    public string Id { get; set; } = null!;

    [Column("main_category_id")]
    public string MainCategoryId { get; set; } = null!;

    [Column("name")]
    public string Name { get; set; } = null!;

    [Column("icon")]
    public string Icon { get; set; } = "folder";

    [Column("sort_order")]
    public int SortOrder { get; set; }

    [Column("created_at")]
    public DateTime CreatedAt { get; set; }
}
