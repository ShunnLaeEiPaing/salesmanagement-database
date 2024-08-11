window.addEventListener('DOMContentLoaded', function () {
  const token = localStorage.getItem("token");

  fetchSaleOrders();

  const form = document.querySelector("#form");

  function fetchSaleOrders(filterOptions = {}) {
    fetch('/saleorders/filter', {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'Authorization': `Bearer ${token}`
      },
      body: JSON.stringify(filterOptions)
    })
      .then(response => response.json())
      .then(body => {
        if (body.error) throw new Error(body.error);
        const saleOrders = body.saleOrders;
        const tbody = document.querySelector("#product-tbody");
        tbody.innerHTML = "";
        console.log(body);
        saleOrders.forEach(saleOrder => {
          const row = document.createElement("tr");
          row.classList.add("product");

          const cells = {
            name: saleOrder.product.name,
            description: saleOrder.product.description,
            imageUrl: `<img src="${saleOrder.product.imageUrl}" alt="Product Image">`,
            unitPrice: saleOrder.product.unitPrice,
            quantity: saleOrder.quantity,
            country: saleOrder.product.country,
            orderId: saleOrder.saleOrderId,
            orderDatetime: new Date(saleOrder.saleOrder.orderDatetime).toLocaleString(),
            status: saleOrder.saleOrder.status,
            productType: saleOrder.product.productType,
            memberUsername: saleOrder.saleOrder.member.username
          };

          for (const [key, value] of Object.entries(cells)) {
            const cell = document.createElement("td");
            cell.innerHTML = value;
            row.appendChild(cell);
          }

          tbody.appendChild(row);
        });
      })
      .catch(error => {
        console.error(error);
      });
  }

  function handleFormSubmission(e) {
    e.preventDefault();
    const formData = new FormData(form);
    const filterOptions = {};

    // Extract values from FormData
    formData.forEach((value, key) => {
      if (key === 'status') {
        filterOptions[key] = formData.getAll(key); // Handle multiple select values
      } else if (value) {
        filterOptions[key] = value;
      }
    });

    // Convert date inputs to MM/DD/YYYY format
    if (filterOptions.minOrderDatetime) {
      filterOptions.minOrderDatetime = convertDateToMMDDYYYY(filterOptions.minOrderDatetime);
    }
    if (filterOptions.maxOrderDatetime) {
      filterOptions.maxOrderDatetime = convertDateToMMDDYYYY(filterOptions.maxOrderDatetime, true);
    }
    if (filterOptions.minDob) {
      filterOptions.minDob = convertDateToMMDDYYYY(filterOptions.minDob);
    }
    if (filterOptions.maxDob) {
      filterOptions.maxDob = convertDateToMMDDYYYY(filterOptions.maxDob, true);
    }

    console.log('Filter Options:', filterOptions);
    fetchSaleOrders(filterOptions);
  }

  // Convert date from YYYY-MM-DD to MM/DD/YYYY
  function convertDateToMMDDYYYY(dateStr, isEndOfDay = false) {
    const [year, month, day] = dateStr.split('-').map(Number);
    const date = new Date(year, month - 1, day);

    if (isEndOfDay) {
      date.setHours(23, 59, 59, 999);
    }

    const mm = String(date.getMonth() + 1).padStart(2, '0');
    const dd = String(date.getDate()).padStart(2, '0');
    const yyyy = date.getFullYear();

    return `${mm}/${dd}/${yyyy}`;
  }

  form.addEventListener("submit", handleFormSubmission);
});
