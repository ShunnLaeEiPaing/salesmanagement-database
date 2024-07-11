window.addEventListener('DOMContentLoaded', function () {
    const token = localStorage.getItem("token");

    fetchMostFav();

    const button = document.querySelector("button");

    function fetchMostFav() {

        fetch(`/favourite/mostFav`, {
            headers: {
                Authorization: `Bearer ${token}`
            },
            method: 'GET'
        })
            .then(function (response) {
                return response.json();
            })
            .then(function (body) {
                console.log("Response Body: ", body);
                if (body.error) throw new Error(body.error);
                const tbody = document.querySelector("#spending-tbody");
                tbody.innerHTML = '';
                body.forEach(function (fav) {
                    const row = document.createElement("tr");

                    const idCell = document.createElement("td");
                    const nameCell = document.createElement("td");
                    const countCell = document.createElement("td");
                    idCell.textContent = fav.prodId;
                    nameCell.textContent = fav.prodName;
                    countCell.textContent = fav.favCount;

                    row.appendChild(idCell);
                    row.appendChild(nameCell);
                    row.appendChild(countCell);

                    tbody.appendChild(row);
                });
            })
            .catch(function (error) {
                console.error(error);
            });
    }


});