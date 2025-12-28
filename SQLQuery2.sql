SELECT TOP 5
    c.CustomerID, 
    c.Name AS CustomerName, 
    SUM(so.TotalAmount) AS TotalSpent
FROM dbo.Customer c
JOIN dbo.SalesOrder so ON c.CustomerID = so.CustomerID
GROUP BY c.CustomerID, c.Name
ORDER BY TotalSpent DESC;

SELECT 
    s.SupplierID, 
    s.Name AS SupplierName, 
    COUNT(DISTINCT pod.ProductID) AS ProductCount
FROM dbo.Supplier s
JOIN dbo.PurchaseOrder po ON s.SupplierID = po.SupplierID
JOIN dbo.PurchaseOrderDetail pod ON po.OrderID = pod.OrderID
GROUP BY s.SupplierID, s.Name
HAVING COUNT(DISTINCT pod.ProductID) > 10;

SELECT 
    p.ProductID, 
    p.Name AS ProductName, 
    SUM(sod.Quantity) AS TotalOrderQuantity
FROM dbo.Product p
JOIN dbo.SalesOrderDetail sod ON p.ProductID = sod.ProductID
WHERE p.ProductID NOT IN (SELECT DISTINCT ProductID FROM dbo.ReturnDetail)
GROUP BY p.ProductID, p.Name;

SELECT 
    c.CategoryID, 
    c.Name AS CategoryName, 
    p.Name AS ProductName, 
    p.Price
FROM dbo.Category c
JOIN dbo.Product p ON c.CategoryID = p.CategoryID
WHERE p.Price = (
    SELECT MAX(Price) 
    FROM dbo.Product 
    WHERE CategoryID = c.CategoryID
);

SELECT 
    so.OrderID, 
    c.Name AS CustomerName, 
    p.Name AS ProductName, 
    cat.Name AS CategoryName, 
    s.Name AS SupplierName, 
    sod.Quantity
FROM dbo.SalesOrder so
JOIN dbo.Customer c ON so.CustomerID = c.CustomerID
JOIN dbo.SalesOrderDetail sod ON so.OrderID = sod.OrderID
JOIN dbo.Product p ON sod.ProductID = p.ProductID
JOIN dbo.Category cat ON p.CategoryID = cat.CategoryID
-- Supplier nikalne ke liye PurchaseOrderDetail aur Supplier table ko join kiya gaya hai
LEFT JOIN dbo.PurchaseOrderDetail pod ON p.ProductID = pod.ProductID
LEFT JOIN dbo.PurchaseOrder po ON pod.OrderID = po.OrderID
LEFT JOIN dbo.Supplier s ON po.SupplierID = s.SupplierID
ORDER BY so.OrderID;


SELECT TOP 5
    c.CustomerID, 
    c.Name AS CustomerName, 
    SUM(so.TotalAmount) AS TotalSpent
FROM dbo.Customer c
JOIN dbo.SalesOrder so ON c.CustomerID = so.CustomerID
GROUP BY c.CustomerID, c.Name
ORDER BY TotalSpent DESC;

WITH RankedOrders AS (
    SELECT 
        c.CustomerID, 
        c.Name AS CustomerName, 
        so.OrderID, 
        so.TotalAmount,
        RANK() OVER (PARTITION BY c.CustomerID ORDER BY so.TotalAmount DESC) AS OrderRank
    FROM dbo.Customer c
    JOIN dbo.SalesOrder so ON c.CustomerID = so.CustomerID
)
SELECT 
    CustomerID, 
    CustomerName, 
    OrderID, 
    TotalAmount
FROM RankedOrders
WHERE OrderRank <= 3;

SELECT 
    p.ProductID, 
    p.Name AS ProductName, 
    so.OrderID, 
    so.OrderDate, 
    sod.Quantity,
    -- Pichli sale ki quantity nikalne ke liye
    LAG(sod.Quantity) OVER (PARTITION BY p.ProductID ORDER BY so.OrderDate) AS PrevQuantity,
    -- Agli sale ki quantity nikalne ke liye
    LEAD(sod.Quantity) OVER (PARTITION BY p.ProductID ORDER BY so.OrderDate) AS NextQuantity
FROM dbo.Product p
JOIN dbo.SalesOrderDetail sod ON p.ProductID = sod.ProductID
JOIN dbo.SalesOrder so ON sod.OrderID = so.OrderID
ORDER BY p.ProductID, so.OrderDate;

-- Agar pehle se koi query likhi hai to uske baad GO lagayein
GO 

CREATE VIEW dbo.vw_CustomerOrderSummary AS
SELECT 
    c.CustomerID, 
    c.Name AS CustomerName, 
    COUNT(so.OrderID) AS TotalOrders, 
    ISNULL(SUM(so.TotalAmount), 0) AS TotalAmountSpent, 
    MAX(so.OrderDate) AS LastOrderDate
FROM dbo.Customer c
LEFT JOIN dbo.SalesOrder so ON c.CustomerID = so.CustomerID
GROUP BY c.CustomerID, c.Name;
GO

-- View ko check karne ke liye niche wali line chalayein
SELECT * FROM dbo.vw_CustomerOrderSummary;

GO -- Pichle batch ko khatam karne ke liye

CREATE PROCEDURE dbo.sp_GetSupplierSales
    @SupplierID INT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT 
        s.SupplierID,
        s.Name AS SupplierName,
        ISNULL(SUM(sod.Quantity * sod.UnitPrice), 0) AS TotalSalesAmount
    FROM dbo.Supplier s
    -- Supplier ko un products se link karna jo unho ne supply kiye
    JOIN dbo.PurchaseOrder po ON s.SupplierID = po.SupplierID
    JOIN dbo.PurchaseOrderDetail pod ON po.OrderID = pod.OrderID
    -- Ab un products ki sales nikalna
    JOIN dbo.SalesOrderDetail sod ON pod.ProductID = sod.ProductID
    WHERE s.SupplierID = @SupplierID
    GROUP BY s.SupplierID, s.Name;
END
GO



