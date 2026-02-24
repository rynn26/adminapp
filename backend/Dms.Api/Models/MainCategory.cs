using Postgrest.Attributes;
using Postgrest.Models;

namespace Dms.Api.Models;

[Table("main_categories")]
public class MainCategory : BaseModel
{
    [PrimaryKey("id", false)]
    public string Id { get; set; } = null!;

    [Column("name")]
    public string Name { get; set; } = null!;

    [Column("description")]
    public string Description { get; set; } = "";

    [Column("icon_name")]
    public string IconName { get; set; } = "folder";

    [Column("color")]
    public string Color { get; set; } = "2F5FD0";

    [Column("sort_order")]
    public int SortOrder { get; set; }

    [Column("created_at")]
    public DateTime CreatedAt { get; set; }
}
