using JamesThewAPI.Domain.Common;

namespace JamesThewAPI.Domain.Entities;

public class WeekendClass : BaseEntity
{
    public string TitleEn { get; set; } = string.Empty;
    public string TitleVi { get; set; } = string.Empty;
    public string DescriptionEn { get; set; } = string.Empty;
    public string DescriptionVi { get; set; } = string.Empty;
    public string Location { get; set; } = string.Empty;
    public DateTime ClassDate { get; set; }
    public decimal PriceUsd { get; set; } // 15.00 - 25.00
    public int MaxSeats { get; set; }
    public int AvailableSeats { get; set; }

    public ICollection<ClassRegistration> Registrations { get; set; } = new List<ClassRegistration>();
}
