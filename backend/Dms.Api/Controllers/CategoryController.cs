using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Dms.Api.Models;
using Dms.Api.Services;

namespace Dms.Api.Controllers;

[Authorize]
public class CategoryController : BaseController
{
    public CategoryController(ISupabaseService supabaseService) : base(supabaseService) { }

    [HttpGet]
    public async Task<IActionResult> GetCategories()
    {
        var response = await Supabase.From<MainCategory>()
            .Order(x => x.SortOrder, Postgrest.Constants.Ordering.Ascending)
            .Get();
            
        return Ok(response.Models);
    }

    [HttpGet("{mainCategoryId}/subcategories")]
    public async Task<IActionResult> GetSubCategories(string mainCategoryId)
    {
        var response = await Supabase.From<SubCategory>()
            .Where(x => x.MainCategoryId == mainCategoryId)
            .Order(x => x.SortOrder, Postgrest.Constants.Ordering.Ascending)
            .Get();

        return Ok(response.Models);
    }
}
