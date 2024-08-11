

function fetchCartItems(token) {
    return fetch('/carts', {
        headers: {
            Authorization: `Bearer ${token}`
        }
    })
        .then(function (response) {
            return response.json();
        })
        .then(function (body) {
            if (body.error) throw new Error(body.error);
            console.log(body);
            const cartItems = body;
            const tbody = document.querySelector("#cart-items-tbody");
            cartItems.forEach(function (cartItem) {
                console.log(cartItem);
                const row = document.createElement("tr");
                row.classList.add("product");
                const descriptionCell = document.createElement("td");
                const countryCell = document.createElement("td");
                const quantityCell = document.createElement("td");
                const unitPriceCell = document.createElement("td");
                const subTotalCell = document.createElement("td");
                const updateButtonCell = document.createElement("td");
                const deleteButtonCell = document.createElement("td");
                const checkboxCell = document.createElement("td");
                const updateButton = document.createElement("button");
                const deleteButton = document.createElement("button");
                const checkbox = document.createElement("input");
                checkbox.type = "checkbox";
                checkbox.dataset.id = cartItem.id;
                checkbox.dataset.productId = cartItem.product.id;

                descriptionCell.textContent = cartItem.product.description;
                countryCell.textContent = cartItem.product.country;
                unitPriceCell.textContent = cartItem.product.unitPrice;
                updateButtonCell.appendChild(updateButton);
                deleteButtonCell.appendChild(deleteButton);
                checkboxCell.appendChild(checkbox);

                // Make quantityCell an editable input field
                const quantityInput = document.createElement("input");
                quantityInput.type = "number";
                quantityInput.value = cartItem.quantity;
                quantityInput.addEventListener("input", function () {
                    // Only allow numeric values
                    this.value = this.value.replace(/[^0-9]/g, "");
                });
                quantityCell.appendChild(quantityInput);
                subTotalCell.textContent = cartItem.product.unitPrice * cartItem.quantity;

                updateButton.textContent = "Update";
                deleteButton.textContent = "Delete";

                // Add event listener to updateButton
                updateButton.addEventListener("click", function () {
                    const updatedQuantity = quantityInput.value;
                    const updatedCartItem = {
                        quantity: Number(updatedQuantity),
                        productId: cartItem.productId // Add the missing value for 'productId'
                    };

                    fetch(`/carts/update/${cartItem.id}`, {
                        method: 'PUT',
                        headers: {
                            'Content-Type': 'application/json',
                            Authorization: `Bearer ${token}`
                        },
                        body: JSON.stringify(updatedCartItem)
                    })
                        .then(function (response) {
                            alert('Updated quantity');
                            location.reload();
                            // return response.json();
                        })
                        .then(function () {
                            // Handle response
                        })
                        .catch(function (error) {
                            console.error(error);
                        });
                });

                // Add event listener to deleteButton
                deleteButton.addEventListener("click", function () {
                    if (confirm("Are you sure you want to delete this item?")) {
                        fetch(`/carts/delete/${cartItem.id}`, {
                            method: 'DELETE',
                            headers: {
                                'Content-Type': 'application/json',
                                Authorization: `Bearer ${token}`
                            },
                            body: JSON.stringify({ product_id: cartItem.product.id })
                        })
                            .then(function (response) {
                                return response.json();
                            })
                            .then(function (data) {
                                alert(data.message);
                                location.reload();
                                console.log(data)
                            })
                            .catch(function (error) {
                                alert(error.message);
                                console.error(error);
                            });
                    }
                });

                const bulkUpdate = document.querySelector('#bulk-update');
                const bulkDelete = document.querySelector('#bulk-delete');
                const selectCheckBox = document.getElementById("selectAll");

                selectCheckBox.addEventListener("change", function () {
                    const checkBoxes = tbody.querySelectorAll("input[type='checkbox']");
                    checkBoxes.forEach(function (checkbox) {
                        checkbox.checked = selectCheckBox.checked;
                    });
                });

                row.appendChild(checkboxCell);
                row.appendChild(descriptionCell);
                row.appendChild(countryCell);
                row.appendChild(subTotalCell);
                row.appendChild(unitPriceCell);
                row.appendChild(quantityCell);
                row.appendChild(updateButtonCell);
                row.appendChild(deleteButtonCell);

                tbody.appendChild(row);
            });

            const bulkUpdate = document.querySelector('#bulk-update');
            const bulkDelete = document.querySelector('#bulk-delete');
            const checkOutBtn = document.getElementById('checkout-button');

            bulkUpdate.addEventListener("click", function () {
                const selectedItems = [];
                const checkboxes = document.querySelectorAll("#cart-items-tbody input[type='checkbox']:checked");

                checkboxes.forEach(function (checkbox) {
                    const row = checkbox.closest("tr");
                    console.log(checkbox.dataset);
                    const cartId = checkbox.dataset.id;
                    const productId = checkbox.dataset.productId;
                    const quantityInput = row.querySelector("input[type='number']").value;

                    if (cartId && productId) {
                        selectedItems.push({
                            id: cartId,
                            product_id: productId,
                            quantity: Number(quantityInput)
                        });
                    }
                });

                if (selectedItems.length === 0) {
                    alert("Please select at least one item to update.");
                    return;
                }

                console.log(selectedItems);
                fetch('/carts/multipleUpdate', {
                    method: 'PUT',
                    headers: {
                        'Content-Type': 'application/json',
                        Authorization: `Bearer ${token}`
                    },
                    body: JSON.stringify({ cartItems: selectedItems })
                })
                    .then(function (response) {
                        if (response.ok) {
                            alert('Updated quantities for selected items.');
                            location.reload();
                        } else {
                            alert('Failed to update quantities.');
                            console.error(response.statusText);
                        }
                    })
                    .catch(function (error) {
                        console.error('Error updating cart items:', error);
                    });
            })

            bulkDelete.addEventListener("click", function () {
                const selectedItems = [];
                const checkboxes = document.querySelectorAll("#cart-items-tbody input[type='checkbox']:checked");

                checkboxes.forEach(function (checkbox) {
                    const row = checkbox.closest("tr");
                    console.log(checkbox.dataset);
                    const cartId = checkbox.dataset.id;
                    const productId = checkbox.dataset.productId;

                    if (cartId && productId) {
                        selectedItems.push({
                            id: cartId,
                            product_id: productId
                        });
                    }
                });

                if (selectedItems.length === 0) {
                    alert("Please select at least one item to update.");
                    return;
                }

                console.log(selectedItems);
                fetch('/carts/multipleDelete', {
                    method: 'DELETE',
                    headers: {
                        'Content-Type': 'application/json',
                        Authorization: `Bearer ${token}`
                    },
                    body: JSON.stringify({ cartItems: selectedItems })
                })
                    .then(function (response) {
                        if (response.ok) {
                            alert('Deleted successfully');
                            location.reload();
                        } else {
                            alert('Failed to delete items.');
                            console.error(response.statusText);
                        }
                    })
                    .catch(function (error) {
                        console.error('Error deleting cart items:', error);
                    });
            })

            checkOutBtn.addEventListener("click", function () {
                const selectedItems = [];
                const checkboxes = document.querySelectorAll("#cart-items-tbody input[type='checkbox']:checked");

                checkboxes.forEach(function (checkbox) {
                    const row = checkbox.closest("tr");
                    console.log(checkbox.dataset);
                    const cartId = checkbox.dataset.id;

                    if (cartId) {
                        selectedItems.push({
                            id: cartId
                        });
                    }
                });

                if (selectedItems.length === 0) {
                    alert("Please select at least one item to check out.");
                    return;
                }

                console.log(selectedItems);
                fetch('/carts/checkout', {
                    method: 'POST',
                    headers: {
                        'Content-Type': 'application/json',
                        Authorization: `Bearer ${token}`
                    },
                    body: JSON.stringify({
                        cartItemIds: selectedItems.map(item => (parseInt(item.id, 10)))
                    })
                })
                    .then(function (response) {
                        if (response.ok) {
                            location.reload();
                        } else {
                            alert('Failed to place order.');
                            console.error(response.statusText);
                        }
                    })
                    .catch(function (error) {
                        console.error('Error placing order', error);
                    });
            })
        })
        .catch(function (error) {
            console.error(error);
        });
}

function fetchCartSummary(token) {
    return fetch('/carts/cartSummary', {
        method: 'GET',
        headers: {
            Authorization: `Bearer ${token}`
        }
    })
        .then(function (response) {
            return response.json();
        })
        .then(function (body) {
            //console.log(body);
            if (body.error) throw new Error(body.error);
            const cartSummary = body;
            const cartSummaryDiv = document.querySelector("#cart-summary");
            const cartSummaryLabel1 = document.createElement("label");
            cartSummaryLabel1.textContent = "Total Quantity: ";
            cartSummaryLabel1.classList.add("label");
            const cartSummaryValue1 = document.createElement("span");
            cartSummaryValue1.textContent = cartSummary.totalQuantity;
            cartSummaryValue1.classList.add("value");
            const cartSummaryLabel2 = document.createElement("label");
            cartSummaryLabel2.textContent = "Total Checkout Price: ";
            cartSummaryLabel2.classList.add("label");
            const cartSummaryValue2 = document.createElement("span");
            cartSummaryValue2.textContent = cartSummary.totalCheckoutPrice;
            cartSummaryValue2.id = "cartvalue2";
            cartSummaryValue2.classList.add("value");
            const cartSummaryLabel3 = document.createElement("label");
            cartSummaryLabel3.textContent = "Total Unique Products: ";
            cartSummaryLabel3.classList.add("label");
            const cartSummaryValue3 = document.createElement("span");
            cartSummaryValue3.textContent = cartSummary.totalDistinctProducts;
            cartSummaryValue3.classList.add("value");

            cartSummaryDiv.appendChild(cartSummaryLabel1);
            cartSummaryDiv.appendChild(cartSummaryValue1);
            cartSummaryDiv.appendChild(document.createElement("br"));
            cartSummaryDiv.appendChild(cartSummaryLabel2);
            cartSummaryDiv.appendChild(cartSummaryValue2);
            cartSummaryDiv.appendChild(document.createElement("br"));
            cartSummaryDiv.appendChild(cartSummaryLabel3);
            cartSummaryDiv.appendChild(cartSummaryValue3);
        })
        .catch(function (error) {
            console.error(error);
        });
}

function fetchDiscount(token) {
    return fetch('/members', {
        method: 'GET',
        headers: {
            Authorization: `Bearer ${token}`
        }
    })
        .then(function (response) {
            return response.json();
        })
        .then(function (body) {
            console.log(body);
            if (body.error) throw new Error(body.error);
            const discountDiv = document.querySelector("#discount");
            const discountLabel1 = document.createElement("label");
            discountLabel1.textContent = "Total Credits: ";
            discountLabel1.classList.add("label");
            const discountValue1 = document.createElement("span");
            discountValue1.textContent = body.credits;
            discountValue1.classList.add("value");
            const discountLabel2 = document.createElement("label");
            discountLabel2.textContent = "Total Price with discount: ";
            discountLabel2.classList.add("label");
            let discountValue2 = document.createElement("span");
            const cartSummaryValueElement = document.getElementById("cartvalue2");
            let discountPrice = 0;
            const totalPrice = cartSummaryValueElement ? parseFloat(cartSummaryValueElement.textContent) : null;

            if(body.credits < 50){
                discountPrice = totalPrice;
            }else if(body.credits >= 50 && body.credits < 100){
                discountPrice = totalPrice - (totalPrice * 0.1);
            }else if(body.credits >= 100 && body.credits < 200){
                discountPrice = totalPrice - (totalPrice * 0.2)
            }else if (body.credits >= 200 && body.credits < 500){
                discountPrice = totalPrice - (totalPrice * 0.35)
            }else{
                discountPrice = totalPrice - (totalPrice * 0.5);
            }
            discountValue2.textContent = discountPrice;

            discountDiv.appendChild(discountLabel1);
            discountDiv.appendChild(discountValue1);
            discountDiv.appendChild(document.createElement("br"));
            discountDiv.appendChild(discountLabel2);
            discountDiv.appendChild(discountValue2);
            discountDiv.appendChild(document.createElement("br"));

        })
        .catch(function (error) {
            console.error(error);
        });
}

window.addEventListener('DOMContentLoaded', function () {
    const token = localStorage.getItem("token");
    fetchCartItems(token)
        .then(function () {
            fetchCartSummary(token);
            fetchDiscount(token);
        });
});

