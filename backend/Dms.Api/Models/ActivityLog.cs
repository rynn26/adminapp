using Postgrest.Attributes;
using Postgrest.Models;

namespace Dms.Api.Models;

[Table("activity_logs")]
public class ActivityLog : BaseModel
{
    [PrimaryKey("id", false)]
    public string Id { get; set; } = null!;

    [Column("user_id")]
    public string? UserId { get; set; }

    [Column("action")]
    public string Action { get; set; } = null!;

    [Column("details")]
    public string Details { get; set; } = "";

    [Column("created_at")]
    public DateTime CreatedAt { get; set; }
}
