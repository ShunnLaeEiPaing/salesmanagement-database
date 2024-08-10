window.addEventListener('DOMContentLoaded', function () {
    const token = localStorage.getItem("token");

    fetch('/products', {
        headers: {
            Authorization: `Bearer ${token}`
        }
    })
        .then(function (response) {
            return response.json();
        })
        .then(function (body) {
            if (body.error) throw new Error(body.error);
            const products = body.products;
            const tbody = document.querySelector("#product-tbody");
            products.forEach(function (product) {
                const row = document.createElement("tr");
                row.classList.add("product");
                const nameCell = document.createElement("td");
                const descriptionCell = document.createElement("td");
                const unitPriceCell = document.createElement("td");
                const countryCell = document.createElement("td");
                const productTypeCell = document.createElement("td");
                const imageUrlCell = document.createElement("td");
                const manufacturedOnCell = document.createElement("td");
                const viewProductCell = document.createElement("td");
                const addFavouriteCell = document.createElement("td");
                const addToCartCell = document.createElement("td");

                nameCell.textContent = product.name
                descriptionCell.textContent = product.description;
                unitPriceCell.textContent = product.unitPrice;
                countryCell.textContent = product.country;
                productTypeCell.textContent = product.productType;
                imageUrlCell.innerHTML = `<img src="${product.imageUrl}" alt="Product Image">`;
                manufacturedOnCell.textContent = new Date(product.manufacturedOn).toLocaleString();
                const viewProductButton = document.createElement("button");
                viewProductButton.textContent = "View Product";
                viewProductButton.addEventListener('click', function () {
                    localStorage.setItem("productId", product.id);
                    window.location.href = `/product/retrieve`;
                });
                viewProductCell.appendChild(viewProductButton);

                const addFavouriteButton = document.createElement("button");
                addFavouriteButton.textContent = "Add To Favourite";
                addFavouriteButton.addEventListener('click', function () {
                    addToFavorites(product.id);
                });
                addFavouriteCell.appendChild(addFavouriteButton);

                const addToCartButton = document.createElement("button");
                addToCartButton.textContent = "Add to Cart";
                addToCartButton.addEventListener('click', function () {
                    localStorage.setItem("cartProductId", product.id);
                    window.location.href = `/cart/create`;
                });
                addToCartCell.appendChild(addToCartButton);
                row.appendChild(nameCell);
                row.appendChild(descriptionCell);
                row.appendChild(unitPriceCell);
                row.appendChild(countryCell);
                row.appendChild(productTypeCell);
                row.appendChild(imageUrlCell);
                row.appendChild(manufacturedOnCell);
                row.appendChild(viewProductCell);
                row.appendChild(addFavouriteCell);
                row.appendChild(addToCartCell);
                tbody.appendChild(row);
            });
        })
        .catch(function (error) {
            console.error(error);
        });

    // ... existing code ...

    function addToFavorites(productId) {
        const token = localStorage.getItem("token");
        const data = { productId: productId }; // Create the data object with the productId

        fetch(`/favourite/create`, {
            method: 'POST',
            headers: {
                'Content-Type': 'application/json',
                Authorization: `Bearer ${token}`
            },
            body: JSON.stringify(data) // Pass the data object as JSON
        })
            .then(function (response) {
                if (response.ok) {
                    window.location.href = '/favourite/create';
                    console.log('Added to favorites'); // Redirect to favorites page
                } else {
                    return response.json(); // Parse the response body as JSON
                }
            })
            .then(function (errorData) {
                if (errorData && errorData.error) {

                    throw new Error(errorData.error); // Throw an error with the specific error message received from the server
                }
            })
            .catch(function (error) {
                console.error(error);
                alert(error.message);
                // Display an error message or handle the error as needed
            });
    }

    // ... rest of the code ...
});
