using Postgrest.Attributes;
using Postgrest.Models;

namespace Dms.Api.Models;

[Table("profiles")]
public class AppProfile : BaseModel
{
    [PrimaryKey("id", false)]
    public string Id { get; set; } = null!;

    [Column("email")]
    public string Email { get; set; } = null!;

    [Column("full_name")]
    public string FullName { get; set; } = "";

    [Column("role")]
    public string Role { get; set; } = "editor";

    [Column("department")]
    public string? Department { get; set; }

    [Column("created_at")]
    public DateTime CreatedAt { get; set; }

    public bool IsSuperAdmin => Role == "super_admin";
}
